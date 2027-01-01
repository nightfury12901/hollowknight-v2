extends Node3D
## The Heartwood Basin as the Rootbound Monarch's body. It stands from the moment Kael comes near until the basin is
## quiet again, and it is what changes from stage to stage:
##   asleep     the king is one more shape in the roots. Leaves stir, the birds stop, the heart lights as Kael walks in
##   duel       columns stand, the air is still
##   awake      great roots climb the walls, columns go over, three growth nodes open on the floor (nodes)
##   broken     more of it falls, the light turns
##   last_root  every root in the basin stands up round him
##   after      they let go: the roots go down, colour and birdsong come back
## Nothing here but a hedge, a perch and the feet of the columns is solid, and none of them stands on a way out.

const Art := preload("res://scripts/world/vareth/vareth_art.gd")
const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const FLOOR := -24.0
const C := Vector3(-440.0, FLOOR, -40.0)
const SEAT := Vector3(-440.0, FLOOR, -44.0)
const HALF := 1.15
const NODES := [Vector3(-451.0, FLOOR, -36.5), Vector3(-438.5, FLOOR, -28.0), Vector3(-428.6, FLOOR, -36.0)]
const PERCH := 1.0             # the third node sits on a root this high: a jump up, and the tide goes under it
const SAP := Color("#ffb347")
const SICK := Color("#b46cff")

var g
var stage := "asleep"
var t := 0.0
var clock := 0.0
var sleeper: Node3D
var heart: OmniLight3D
var nodes: Array = []          # {"root","core","light","at","share","open","alive","t","kind"}
var giants: Array = []         # {"n","up","want","sway"}
var columns: Array = []        # {"n","body","down","dir"}
var tides: Array = []          # {"c","r","v","gaps","hit","mm","far"}
var spears: Array = []         # {"n","at","t"}
var leaves: CPUParticles3D
var spores: CPUParticles3D
var hush := 0.0
var heal := -1.0
var offered := false
var solids: Array = []
var binds: Array = []
static var _mesh := {}

# --- Roots ---------------------------------------------------------------------------------------
## A root along `pts`, r0 thick at its foot and r1 at its tip, ridged and thorned.
static func tube(pts: PackedVector3Array, r0: float, r1: float, thorns := 0, sd := 1, sides := 8) -> ArrayMesh:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = sd
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size() - 1
	var rings: Array = []
	var along := 0.0
	for i in n + 1:
		var tan := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var ax := tan.cross(Vector3.RIGHT if absf(tan.x) < 0.9 else Vector3.UP).normalized()
		var ay := tan.cross(ax).normalized()
		var r := lerpf(r0, r1, pow(float(i) / n, 0.8)) * (1.0 + 0.14 * sin(i * 2.3 + sd))
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
		var ring: Array = []
		for s in sides + 1:
			var an := TAU * float(s) / sides
			ring.append([pts[i] + (ax * cos(an) + ay * sin(an)) * r * (1.0 + 0.16 * sin(an * 3.0 + i * 0.6)), Vector2(float(s) / sides * 1.5, along * 0.4)])
		rings.append(ring)
	for i in n:
		for s in sides:
			for v in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s], [i + 1, s + 1], [i, s + 1]]:
				st.set_uv(rings[v[0]][v[1]][1])
				st.add_vertex(rings[v[0]][v[1]][0])
	for k in thorns:
		var i := rnd.randi_range(1, n - 1)
		var c := pts[i]
		var an := rnd.randf() * TAU
		var tan := (pts[i + 1] - pts[i - 1]).normalized()
		var ax := tan.cross(Vector3.RIGHT if absf(tan.x) < 0.9 else Vector3.UP).normalized()
		var out := (ax * cos(an) + tan.cross(ax) * sin(an) + tan * 0.35).normalized()
		var r := lerpf(r0, r1, float(i) / n)
		var side := out.cross(tan).normalized()
		var foot := [side * r * 0.45, tan * r * 0.45, -side * r * 0.45, -tan * r * 0.45]
		for q in 4:
			st.set_uv(Vector2(0.0, 0.0))
			st.add_vertex(c + out * r * 0.7 + foot[q])
			st.set_uv(Vector2(0.3, 0.0))
			st.add_vertex(c + out * r * 0.7 + foot[(q + 1) % 4])
			st.set_uv(Vector2(0.1, 0.6))
			st.add_vertex(c + out * (r * 1.7 + 0.12))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func root_mat(sick := false) -> Material:
	return Art.mat("vk_corrupt" if sick else "vk_root")

static func _once(key: String, make: Callable) -> Mesh:
	if not _mesh.has(key):
		_mesh[key] = make.call()
	return _mesh[key]

const GROW := preload("res://assets/shaders/root_grow.gdshader")
static var _grow_mat := {}

## The living skin of a root. kind: "root" brown and mossed, "sick" black with violet sap; many = drawn as a MultiMesh.
static func live_mat(kind := "root", many := false) -> ShaderMaterial:
	var id := kind + str(many)
	if not _grow_mat.has(id):
		var m := ShaderMaterial.new()
		m.shader = GROW
		m.set_shader_parameter("many", many)
		if kind == "sick":
			m.set_shader_parameter("bark", Color("#2a1f2b"))
			m.set_shader_parameter("bark_hi", Color("#6b5668"))
			m.set_shader_parameter("deep", Color("#08060a"))
			m.set_shader_parameter("sap", Color("#b04cff"))
			m.set_shader_parameter("moss", 0.0)
			m.set_shader_parameter("vein", 0.8)
		_grow_mat[id] = m
	return _grow_mat[id]

## Roots for root_grow.gdshader. Each: [foot x, foot z, heading, length, thickness, lean, bend, delay].
static func sprout(defs: Array, rings := 16, sides := 9, thorns := 5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var big := 0.0
	var put := func(d: Array, uv: Vector2, c: Color) -> void:
		st.set_custom(0, Color(d[0], d[1], d[2], d[3]))
		st.set_custom(1, Color(d[4], d[5], d[6], d[7]))
		st.set_uv(uv)
		st.set_color(c)
		st.set_normal(Vector3.UP)
		st.set_tangent(Plane(1, 0, 0, 1))
		st.add_vertex(Vector3(cos(uv.x * TAU), uv.y, sin(uv.x * TAU)))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 9
	for d in defs:
		big = maxf(big, float(d[3]) + Vector2(d[0], d[1]).length())
		for i in rings:
			for s in sides:
				for v in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s], [i + 1, s + 1], [i, s + 1]]:
					put.call(d, Vector2(float(v[1]) / sides, float(v[0]) / rings), Color(0, 0, 0))
		for k in thorns:
			var u := rnd.randf_range(0.14, 0.82)
			var a := rnd.randf()
			var w := 0.045
			var l := 0.4 / float(rings)
			var tip := Vector2(a, u + l)
			var foot := [Vector2(a - w, u), Vector2(a, u - l), Vector2(a + w, u), Vector2(a, u + l)]
			for q in 4:
				put.call(d, foot[q], Color(0, 0, 0))
				put.call(d, foot[(q + 1) % 4], Color(0, 0, 0))
				put.call(d, tip, Color(0.62, 1, 0))
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-big, -big, -big), Vector3.ONE * big * 2.0)
	return m

## What comes up out of the floor under him, four kinds: a few thick ones that arch over and out, no two at once.
static func burst_mesh(k: int) -> Mesh:
	return _once("burst%d" % k, func():
		var rnd := RandomNumberGenerator.new()
		rnd.seed = 40 + k
		var defs := []
		for i in 6:
			var an := TAU * i / 6.0 + rnd.randf_range(-0.35, 0.35)
			var big := i % 3 == 0
			var l := rnd.randf_range(3.4, 4.6) if big else rnd.randf_range(1.8, 2.9)
			defs.append([cos(an) * 0.32, sin(an) * 0.32, an, l, 0.30 if big else rnd.randf_range(0.13, 0.19), rnd.randf_range(-0.12, 0.2), rnd.randf_range(1.1, 2.1), rnd.randf_range(0.0, 0.3)])
		return sprout(defs, 14, 9, 4))

## Round him and in over him: feet in a ring, bodies leaning inward.
static func snare_mesh() -> Mesh:
	return _once("snare", func():
		var defs := []
		for i in 7:
			var an := TAU * i / 7.0
			defs.append([cos(an) * 1.15, sin(an) * 1.15, an + 0.5, 3.0 + 0.5 * (i % 3), 0.2 - 0.02 * (i % 3), 0.35, -2.7 - 0.3 * (i % 2), 0.05 * (i % 4)])
		return sprout(defs, 18, 8, 3))

## One thick root over and down again, a thinner one wound through it, and what has budded off them.
static func hedge_mesh(k: int) -> Mesh:
	return _once("hedge%d" % k, func():
		var l := 8.2 + 0.5 * k
		return sprout([[0.0, -1.9, PI * 0.5 + 0.12 * (k - 1.5), l, 0.52, -0.1, 3.5, 0.0], [0.5, 1.7, -PI * 0.5 + 0.3, l * 0.85, 0.3, -0.05, 3.6, 0.1],
			[-0.3, -0.7, 2.4 + k, 3.0, 0.19, 0.1, 1.5, 0.3], [0.2, 0.6, 0.7 + k, 2.6, 0.16, 0.1, 1.7, 0.35], [0.0, -1.6, 4.0, 2.2, 0.2, 0.5, 1.8, 0.2]], 22, 10, 9))

static func _born(n: GeometryInstance3D, g0: float, lash0 := 0.0) -> void:
	n.set_instance_shader_parameter("grow", g0)
	n.set_instance_shader_parameter("lash", lash0)

## How much of a root there is, `x` seconds after it broke the floor: up fast, past its mark, still, and back down.
static func surge(x: float, stay := 0.55, rise := 0.16) -> Vector2:
	if x < 0.0:      # the tips are already through, and the floor is lifting
		return Vector2(0.10 * smoothstep(-0.28, 0.0, x), 0.2)
	if x < rise:
		return Vector2(lerpf(0.10, 1.1, 1.0 - pow(1.0 - x / rise, 2.2)), 1.0)
	var y := x - rise
	var g_ := 1.0 + 0.10 * exp(-y * 7.0) * cos(y * 19.0)
	var down := smoothstep(0.0, 0.62, x - stay)
	return Vector2(g_ * (1.0 - down * down), exp(-y * 5.0) + 0.35 * sin(clampf((x - stay) / 0.62, 0.0, 1.0) * PI))

func _mi(mesh: Mesh, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	parent.add_child(n)
	return n

static func glow_mat(col: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col.darkened(0.45)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = e
	m.roughness = 0.35
	return m

# --- Building ------------------------------------------------------------------------------------
func setup(game) -> void:
	g = game
	name = "MonarchGrove"
	_jobs.append(_heart)
	_jobs.append(_columns)
	for i in 12:
		_jobs.append(_giant.bind(i))
	_jobs.append(_air)
	_asleep()

## It is made a piece at a time while he walks up to it (all in one frame it stood the game still for most of a second).
## Whoever needs the whole of it now asks for the whole.
var _jobs: Array[Callable] = []
func whole() -> void:
	while not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()
	_loading = ""

var _loading := ""
func _a_little() -> void:
	if _loading != "" and ResourceLoader.load_threaded_get_status(_loading) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var from := Time.get_ticks_usec()
	while not _jobs.is_empty() and Time.get_ticks_usec() - from < 3000:
		(_jobs.pop_front() as Callable).call()

func _heart() -> void:
	heart = OmniLight3D.new()
	heart.light_color = SAP
	heart.light_energy = 0.0
	heart.omni_range = 8.0
	add_child(heart)
	heart.position = SEAT + Vector3(0.0, 2.2, 1.6)

func _asleep() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	_loading = CharacterModel.path_of("monarch_v3")
	if _loading != "" and ResourceLoader.load_threaded_request(_loading) != OK:
		_loading = ""
	_jobs.append(_king)
	for i in 11:
		_jobs.append(_bind.bind(i, rnd))
	_jobs.append(_crawl)

func _king() -> void:
	sleeper = CharacterModel.spawn(self, "monarch_v3", SEAT, 1.25)
	if sleeper != null:
		sleeper.rotation.y = PI
		var ap := CharacterModel.player_of(sleeper)
		if ap != null and ap.has_animation("Stagger"):
			ap.play("Stagger")
			ap.seek(1.0, true)
			ap.speed_scale = 0.0

# The basin has grown over it: roots from the floor across its back and arms, stones and litter at its feet.
func _bind(i: int, rnd: RandomNumberGenerator) -> void:
	var an := TAU * i / 11.0 + rnd.randf_range(-0.2, 0.2)
	var d := Vector3(sin(an), 0.0, cos(an))
	var high := rnd.randf_range(1.5, 3.7)
	var over := rnd.randf_range(-0.3, 0.7)
	var m := _mi(sprout([[0.0, 0.0, 0.0, 4.4 + high * 0.9 + over, rnd.randf_range(0.26, 0.44), 0.55 - high * 0.14, 1.35 + 0.1 * high, 0.0],
		[0.3, 0.2, 0.7, 2.2, 0.16, 0.4, 1.8, 0.1]], 20, 9, 5), live_mat("sick" if i % 3 == 0 else "root"))
	m.position = SEAT + d * 4.6 + Vector3.DOWN * 0.3
	m.rotation.y = an + PI * 0.5
	m.set_instance_shader_parameter("seed", 0.09 * i)
	_born(m, 1.0)
	binds.append(m)

func _crawl() -> void:
	for e in [[-3.4, 1.2, 40.0, 0.5], [3.6, 0.4, 200.0, 0.55], [0.4, -3.2, 100.0, 0.7]]:
		var p := Art.piece(self, "vk_root_crawl", SEAT + Vector3(e[0], -0.35, e[1]), e[2], e[3])
		if p != null:
			binds.append(p)

func _columns() -> void:
	# What is left of the hall this was: columns inside the ring of ruins, no two standing the same.
	for e in [[0.75, 18.6, 1.0, 5.0], [2.05, 18.8, 0.86, -7.0], [2.9, 18.2, 1.05, 4.0], [3.65, 18.6, 0.8, -5.0], [5.65, 18.4, 0.95, 6.0]]:
		var a: float = e[0]
		var p := C + Vector3(cos(a), 0.0, sin(a)) * float(e[1])
		var hold := Node3D.new()
		add_child(hold)
		hold.position = p
		hold.rotation = Vector3(deg_to_rad(e[3]) * 0.5, a, deg_to_rad(e[3]))
		var n := Art.piece(hold, "vk_column", Vector3.ZERO, 0.0, float(e[2]))
		if n == null:
			hold.queue_free()
			continue
		var body := _solid(p + Vector3.UP * 3.0, 1.0 * float(e[2]), 6.0)
		columns.append({"n": hold, "body": body, "down": false, "dir": Vector3(cos(a), 0.0, sin(a)).rotated(Vector3.UP, 1.1 if float(e[3]) > 0.0 else -1.1)})

func _solid(at: Vector3, r: float, h: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	cs.shape = cy
	b.add_child(cs)
	add_child(b)
	b.position = at
	solids.append(b)
	return b

# The great roots round the rim. They wait under the floor until the forest is called.
func _giant(i: int) -> void:
	var a := TAU * i / 12.0 + 0.16
	var d := Vector3(cos(a), 0.0, sin(a))
	var at := C + d * (20.2 + 1.5 * (i % 3))
	if at.distance_to(Vector3(-414.4, FLOOR, -35.5)) < 5.0 or at.distance_to(Vector3(-446.0, FLOOR, -17.0)) < 4.5 or at.distance_to(Vector3(-440.0, FLOOR, -61.0)) < 6.0:
		return
	var k := i % 4
	var m := _mi(_once("giant%d" % k, func():
		var l: float = [19.0, 23.0, 16.0, 21.0][k]
		var defs := [[0.0, 0.0, PI, l, 1.25, -0.28, 1.75 + 0.2 * k, 0.0], [0.9, 0.7, PI + 0.6, l * 0.62, 0.62, -0.1, 1.9, 0.12], [-0.6, -0.9, PI - 0.7, l * 0.5, 0.5, 0.1, 1.6, 0.2], [0.5, -0.8, 0.4, l * 0.3, 0.42, 0.5, 1.7, 0.1], [-0.4, 0.9, 1.6, l * 0.26, 0.36, 0.6, 1.5, 0.15]]
		return sprout(defs, 34, 12, 14)), live_mat("sick" if k == 1 else "root"))
	m.position = at + Vector3.DOWN * 0.8
	m.rotation.y = -a
	m.set_instance_shader_parameter("seed", 0.13 * i)
	_born(m, 0.0)
	m.visible = false
	giants.append({"n": m, "at": at, "up": 0.0, "want": 0.0, "sway": randf() * TAU, "wait": 0.12 * (i % 5)})

func _emit(n: int, life: float, tex_col: Array, size: Vector2, up: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.preprocess = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 5, 18)
	p.direction = Vector3(0.5, up, 0.2)
	p.spread = 60.0
	p.gravity = Vector3(0.25, up * 0.35, 0.0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.3
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var gr := Gradient.new()
	gr.set_color(0, tex_col[0])
	gr.set_color(1, tex_col[1])
	p.color_initial_ramp = gr
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if up > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	p.position = C + Vector3.UP * (6.0 if up < 0.0 else 3.0)
	return p

func _air() -> void:
	leaves = _emit(70, 6.0, [Color("#6e7a34"), Color("#a86a2c")], Vector2(0.11, 0.07), -1.0)
	spores = _emit(50, 5.0, [Color(1.0, 0.72, 0.35), Color(0.72, 0.42, 1.0)], Vector2(0.035, 0.035), 0.6)

# --- The nodes -----------------------------------------------------------------------------------
## `plain`: monarch_fight.gd asks for growths in the open, two blows each: no hedge, no perch, none that shuts.
const OPEN_NODES := [Vector3(-446.4, FLOOR, -39.0), Vector3(-439.6, FLOOR, -33.6), Vector3(-433.6, FLOOR, -39.4)]
func open_nodes(share: float, plain := false, places: Array = []) -> void:
	if places.is_empty():
		places = OPEN_NODES if plain else NODES
	for i in places.size():
		var root := Node3D.new()
		add_child(root)
		var at: Vector3 = places[i]
		root.position = at
		var lift := PERCH if i == 2 and not plain else 0.0
		var bulb := Node3D.new()
		root.add_child(bulb)
		bulb.position.y = lift + 1.15
		var ball := SphereMesh.new()
		ball.radius = 0.52
		ball.height = 1.15
		ball.radial_segments = 36
		ball.rings = 22
		var skin := ShaderMaterial.new()
		skin.shader = load("res://assets/shaders/growth_core.gdshader")
		var core := _mi(ball, skin, bulb)
		var petals := []
		for k in 7:      # roots closed round it like fingers; they open and shut
			var an := TAU * k / 7.0
			var hold := Node3D.new()
			bulb.add_child(hold)
			var f := _mi(_once("petal%d" % (k % 3), func(): return sprout([[0.0, 0.0, 0.0, 2.9 + 0.25 * (k % 3), 0.21, 0.95, -2.15, 0.0], [0.2, 0.15, 0.6, 1.3, 0.1, 0.9, 1.0, 0.2]], 14, 8, 4)), live_mat("sick"), hold)
			f.position = Vector3(cos(an) * 0.3, -1.3, sin(an) * 0.3)
			f.rotation.y = -an
			f.set_instance_shader_parameter("seed", 0.21 * k)
			_born(f, 0.0)
			_grow_to(f, 1.0, 0.7 + 0.07 * k)
			petals.append([hold, Vector3(cos(an), 0.0, sin(an)), f])
		var l := OmniLight3D.new()
		l.light_color = SAP
		l.light_energy = 1.8
		l.omni_range = 6.0
		l.position.y = lift + 1.6
		root.add_child(l)
		var extra: Array = []
		if plain:
			pass
		elif i == 0:      # behind a hedge on the king's side: go round it
			for k in 7:
				var an := lerpf(-1.15, 1.15, k / 6.0) + atan2(C.x - at.x, C.z - at.z)
				var m := _mi(hedge_mesh(k % 4), live_mat(), root)
				m.position = Vector3(sin(an), -0.1, cos(an)) * 3.3
				m.rotation.y = an + PI * 0.5
				m.scale = Vector3(0.7, 0.85, 0.55)
				m.set_instance_shader_parameter("seed", 0.17 * k)
				_born(m, 0.0)
				_grow_to(m, 1.0, 0.7 + 0.08 * k)
				extra.append(_solid(at + m.position + Vector3.UP * 1.5, 0.75, 3.2))
		elif i == 2:      # on a knuckle of root
			var pad := CylinderMesh.new()
			pad.top_radius = 2.3
			pad.bottom_radius = 2.9
			pad.height = 1.3
			pad.radial_segments = 18
			_mi(pad, root_mat(), root).position.y = lift - 0.65
			for k in 6:
				var an := TAU * k / 6.0 + 0.3
				var pts := PackedVector3Array()
				for j in 9:
					var u := j / 8.0
					pts.append(Vector3(cos(an + u * 1.5), 0.0, sin(an + u * 1.5)) * lerpf(1.7, 4.2, u) + Vector3.UP * (lift - 0.12 + 0.25 * sin(u * PI) - 1.5 * u * u))
				_mi(tube(pts, 0.34, 0.1, 0, 470 + k), root_mat(k % 2 == 0), root)
			extra.append(_solid(at + Vector3.UP * (lift - 0.75), 2.35, 1.5))
		if i == 2 and not plain:      # the knuckle is pushed up out of the floor
			root.position.y = at.y - 1.6
			create_tween().tween_property(root, "position:y", at.y, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		nodes.append({"plain": plain, "root": root, "bulb": bulb, "core": core, "petals": petals, "light": l, "at": at + Vector3.UP * lift, "share": share, "left": share, "open": 1.0, "shut": false, "alive": true, "t": 0.0, "solids": extra, "hit": 0.0, "i": i})
		g.combat.fx.burst("stone", at + Vector3.UP * 0.4, Vector3.UP, 2.0)
		g.combat.fx.burst("dust", at, Vector3.UP, 2.4)

var seat_n: Array = []
## Its feet go into the floor by the trunk, and the roots there will not let a blade near it.
func seat(at: Vector3) -> void:
	var m := _mi(_once("seat", func():
		var defs := []
		for i in 11:
			var an := TAU * i / 11.0
			defs.append([cos(an) * 3.3, sin(an) * 3.3, an + 0.35, 4.6 + 0.7 * (i % 3), 0.42 - 0.05 * (i % 3), 0.15, -2.1 - 0.25 * (i % 2), 0.04 * (i % 5)])
		return sprout(defs, 20, 10, 6)), live_mat("sick"))
	m.position = at + Vector3.DOWN * 0.3
	_born(m, 0.0)
	_grow_to(m, 1.0, 0.95)
	seat_n.append(m)
	seat_n.append(_solid(at + Vector3.UP * 1.5, 2.7, 3.4))

func unseat() -> void:
	for n in seat_n:
		if n is StaticBody3D:
			solids.erase(n)
			n.queue_free()
		elif is_instance_valid(n):
			_grow_to(n, 0.0, 0.8, true)
	seat_n.clear()

## Grow or draw back a root over `secs`, whipping while it moves.
static func _grow_to(n: GeometryInstance3D, to: float, secs: float, free := false) -> void:
	var a: float = n.get_instance_shader_parameter("grow") if n.get_instance_shader_parameter("grow") != null else 0.0
	var tw := n.create_tween()
	tw.tween_method(func(u: float):
		n.set_instance_shader_parameter("grow", lerpf(a, to, 1.0 - pow(1.0 - u, 2.0) if to > a else u * u))
		n.set_instance_shader_parameter("lash", sin(u * PI) * 0.6), 0.0, 1.0, secs)
	if free:
		tw.tween_callback(n.queue_free)

func alive_nodes() -> Array: return nodes.filter(func(n): return n["alive"])

## The living node nearest to `p`, slow to change its mind.
func nearest(p: Vector3, cur):
	var best = null
	var bd := 1e9
	for n in nodes:
		if n["alive"]:
			var d: float = (n["at"] as Vector3).distance_to(p) - (2.0 if n == cur else 0.0)
			if d < bd:
				bd = d
				best = n
	return best

func node_hurt(n: Dictionary) -> void:
	n["hit"] = 1.0
	g.combat.fx.burst("amber", (n["bulb"] as Node3D).global_position, Vector3.UP, 1.6)
	g.combat.sfx("core_hit", (n["at"] as Vector3) + Vector3.UP, 1.0, randf_range(0.95, 1.1))

func burst_node(n: Dictionary) -> void:
	n["alive"] = false
	var p: Vector3 = (n["bulb"] as Node3D).global_position
	var fx = g.combat.fx
	for k in 3:
		fx.burst("amber", p, Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)), 2.6)
	fx.burst("wood", p, Vector3.UP, 2.6)
	fx.flash(p, SAP, 7.0, 14.0)
	fx.ring(p + Vector3.DOWN, 7.0, Color(SAP, 0.9), 0.5)
	g.combat.sfx("root_burst", p, 4.0, 0.7)
	g.combat.hitstop(0.1)
	g.cam_shake = maxf(g.cam_shake, 0.8)
	for s in n["solids"]:
		if is_instance_valid(s) and (int(n["i"]) != 2 or n["plain"]):
			solids.erase(s)
			s.queue_free()
	(n["core"] as Node3D).visible = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(n["light"], "light_energy", 0.0, 0.6)
	for e in n["petals"]:      # thrown open, then drawn back into the floor
		_grow_to(e[2], 0.0, randf_range(0.9, 1.5))
	if (int(n["i"]) != 2 or n["plain"]):      # (the perch stays: it is still ground to stand on)
		for c in (n["root"] as Node3D).get_children():
			if c is MeshInstance3D:
				_grow_to(c, 0.0, randf_range(0.9, 1.5))

func _tick_nodes(delta: float) -> void:
	for n in nodes:
		if not n["alive"]:
			continue
		n["t"] = float(n["t"]) + delta
		n["hit"] = maxf(0.0, float(n["hit"]) - delta * 4.0)
		# The second one shuts itself up and opens again: that one is struck in time.
		n["shut"] = not n["plain"] and int(n["i"]) == 1 and fmod(float(n["t"]), 7.0) > 4.8
		n["open"] = move_toward(float(n["open"]), 0.0 if n["shut"] else 1.0, delta * 3.2)
		var o: float = n["open"]
		var beat := 0.5 + 0.5 * sin(float(n["t"]) * 4.2)
		(n["core"] as Node3D).scale = Vector3.ONE * (0.92 + 0.09 * beat + 0.2 * float(n["hit"])) * maxf(0.02, smoothstep(0.35, 1.05, float(n["t"])))      # it swells once they are up round it
		var sk := (n["core"] as MeshInstance3D).material_override as ShaderMaterial
		sk.set_shader_parameter("glow", (1.0 + 0.6 * beat) * lerpf(0.25, 1.0, o))
		sk.set_shader_parameter("hit", float(n["hit"]))
		(n["light"] as OmniLight3D).light_energy = (1.2 + 0.8 * beat + 3.0 * float(n["hit"])) * lerpf(0.2, 1.0, o)
		for e in n["petals"]:
			var ax := (e[1] as Vector3).cross(Vector3.UP)
			(e[0] as Node3D).rotation = Vector3.ZERO
			(e[0] as Node3D).rotate(ax, -0.42 * o)
			(e[0] as Node3D).position = (e[1] as Vector3) * (0.42 * o - 0.12)

# --- What it sends at him --------------------------------------------------------------------------
## A ring of roots running out across the floor. He jumps it, steps through it, stands on something, or finds a gap.
func tide(at: Vector3, v := 8.5, gaps := 0, far := 24.0) -> void:
	var a0 := randf() * TAU
	var gs := []
	for i in gaps:
		gs.append(a0 + TAU * i / gaps)
	# Every root of it has its own place in the floor and comes up as the wave goes under it, falls over the way the wave is
	# going, and is drawn down again behind it.
	var spots := []
	var r := 2.4
	var row := 0
	while r < far:
		var cnt := int(TAU * r / 1.9)
		for j in cnt:
			var an := TAU * (j + 0.5 * (row % 2)) / cnt + randf_range(-0.1, 0.1) / r
			if not in_gap(gs, an):
				spots.append([an, r + randf_range(-0.3, 0.3), randf()])
		r += 1.35
		row += 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _once("tide", func(): return sprout([[0.0, 0.0, 0.0, 2.5, 0.24, -0.35, 2.1, 0.0], [0.1, 0.5, 0.5, 1.6, 0.13, -0.1, 1.9, 0.15], [-0.1, -0.5, -0.6, 1.8, 0.15, -0.2, 2.2, 0.1]], 10, 7, 3))
	mm.instance_count = spots.size()
	for j in spots.size():
		var e: Array = spots[j]
		var s := lerpf(0.72, 1.08, float(e[2]))
		# the mesh leans along +X; turned to lean outward
		mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, float(e[0]) - PI * 0.5).scaled(Vector3.ONE * s), Vector3(sin(e[0]), 0.0, cos(e[0])) * float(e[1])))
		mm.set_instance_custom_data(j, Color(0, 0, e[2], 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = live_mat("sick", true)
	n.custom_aabb = AABB(Vector3(-far - 3.0, -1.0, -far - 3.0), Vector3(far * 2.0 + 6.0, 6.0, far * 2.0 + 6.0))
	add_child(n)
	n.position = Vector3(at.x, FLOOR - 0.12, at.z)
	tides.append({"c": Vector3(at.x, FLOOR, at.z), "r": 2.0, "v": v, "gaps": gs, "hit": false, "n": n, "far": far, "puff": 0.0, "spots": spots})
	g.combat.sfx("root_burst", at, 2.0, 0.55)

static func in_gap(gs: Array, an: float) -> bool:
	for a in gs:
		if absf(angle_difference(an, a)) < 0.34:
			return true
	return false

func _tick_tides(delta: float) -> void:
	for i in range(tides.size() - 1, -1, -1):
		var w: Dictionary = tides[i]
		w["r"] = float(w["r"]) + float(w["v"]) * delta
		var r: float = w["r"]
		var n: MultiMeshInstance3D = w["n"]
		if r > float(w["far"]) + 7.0:
			n.queue_free()
			tides.remove_at(i)
			continue
		var sp: Array = w["spots"]
		for j in sp.size():
			var x: float = (r - float(sp[j][1])) / float(w["v"])      # seconds since the wave was under it
			if x > -0.2 and x < 1.1:
				var s := surge(x + 0.07, 0.26, 0.13)
				n.multimesh.set_instance_custom_data(j, Color(s.x, s.y * 0.7, sp[j][2], 0))
		if r > float(w["far"]):
			continue
		w["puff"] = float(w["puff"]) - delta
		if float(w["puff"]) <= 0.0:
			w["puff"] = 0.08
			var an := randf() * TAU
			if not in_gap(w["gaps"], an):
				g.combat.fx.burst("dust", (w["c"] as Vector3) + Vector3(sin(an), 0.05, cos(an)) * r, Vector3.UP, 1.4)
		if w["hit"]:
			continue
		var d: Vector3 = g.player.global_position - (w["c"] as Vector3)
		var flat := Vector2(d.x, d.z).length()
		if absf(flat - r) < 0.55:
			var feet: float = g.player.global_position.y - 0.9 - FLOOR
			if feet < 0.45 and not in_gap(w["gaps"], atan2(d.x, d.z)):
				w["hit"] = true
				var res: String = g.boss_blow(15.0 * _bite(), Vector3(d.x, 0.0, d.z), {"unblockable": true, "heavy": false, "ranged": true})
				if res == "hit" and not g.player_dead:
					g.combat.clash.hurl(Vector3(d.x, 0.0, d.z), 3.5, 6.0)
		elif r > flat + 1.2:
			w["hit"] = true

func _bite() -> float: return g.monarch.hit_scale if g.monarch != null else 1.0

## A root let fall point first from the canopy. The hazard (in monarch_boss.gd) owns the mark and the wound.
const CANOPY := 24.0
## From the roof of the grove, straight down: a rope of it, thick as his body, thrown at the floor.
func spear(at: Vector3, slim := false) -> Node3D:
	var m := _mi(_once("spear_slim", func():
		var l := CANOPY + 0.9
		return sprout([[0.0, 0.0, 0.0, l, 0.44, 0.0, 0.0, 0.0], [0.24, 0.05, 1.0, l * 0.9, 0.14, 0.01, -0.02, 0.06]], 46, 8, 12)) if slim else _once("spear", func():
		var l := CANOPY + 0.9
		return sprout([[0.0, 0.0, 0.0, l, 0.95, 0.0, 0.0, 0.0], [0.45, 0.1, 1.0, l * 0.9, 0.3, 0.01, -0.02, 0.06], [-0.3, 0.4, 3.5, l * 0.8, 0.24, 0.015, -0.03, 0.1]], 46, 9, 16)), live_mat("sick"))
	m.position = at + Vector3.UP * CANOPY
	m.rotation = Vector3(PI, randf() * TAU, 0.0)
	m.set_instance_shader_parameter("seed", randf())
	_born(m, 0.0)
	return m

func spear_down(n: Node3D, at: Vector3, slim := false) -> void:
	spears.append({"n": n, "t": 0.0 if not slim else 1.0})
	var fx = g.combat.fx
	fx.crack(at, 2.6, SICK)
	for i in 5:
		var d := Vector3(sin(TAU * i / 5.0), 0.7, cos(TAU * i / 5.0))
		fx.burst("dust", at, d, 1.8)
	fx.burst("stone", at, Vector3.UP, 2.0)
	g.combat.sfx("slam", at, 1.0, 0.8)
	g.cam_shake = maxf(g.cam_shake, 0.35)

func _tick_spears(delta: float) -> void:
	for i in range(spears.size() - 1, -1, -1):
		var s: Dictionary = spears[i]
		s["t"] = float(s["t"]) + delta
		var x := float(s["t"])
		var back := smoothstep(1.5, 2.9, x)      # it stands a moment, shivering, then is hauled up again
		_born(s["n"], 1.0 - back * back, 0.10 * exp(-x * 4.0) + 0.05 * back)
		if x > 2.9:
			s["n"].queue_free()
			spears.remove_at(i)

# --- Stage to stage ----------------------------------------------------------------------------------
func set_stage(s: String) -> void:
	stage = s
	t = 0.0
	match s:
		"rising":
			_wake_body()
		"duel":
			leaves.emitting = true
			spores.emitting = false
		"awake":
			spores.emitting = true
			_raise(5)
			_topple(2)
		"broken":
			_topple(2)
			_raise(8)
		"last_root":
			_topple(1)
			_raise(12)

func _wake_body() -> void:
	if is_instance_valid(sleeper):
		sleeper.queue_free()
	sleeper = null
	for b in binds:      # what held it is torn off as it stands
		if is_instance_valid(b) and b is GeometryInstance3D:
			var one: GeometryInstance3D = b
			one.set_instance_shader_parameter("lash", 0.35)
			var me := self
			get_tree().create_timer(randf_range(0.2, 1.7)).timeout.connect(func():
				if is_instance_valid(one):
					me.g.combat.fx.burst("wood", one.global_position + Vector3.UP * 1.5, Vector3.UP, 1.4)
					me._grow_to(one, 0.0, 0.75, true))
		elif is_instance_valid(b):
			var tw := create_tween().set_parallel(true)
			tw.tween_property(b, "scale", (b as Node3D).scale * Vector3(1.35, 0.1, 1.35), 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(randf_range(0.2, 1.7))
			tw.tween_property(b, "position:y", (b as Node3D).position.y - 0.7, 0.6).set_delay(2.6)
			tw.chain().tween_callback(b.queue_free)
	binds.clear()
	create_tween().tween_property(heart, "light_energy", 0.0, 1.0)

func _raise(n: int) -> void:
	for i in mini(n, giants.size()):
		giants[(i * 5) % giants.size()]["want"] = 1.0
	g.combat.sfx("root_creak", C, 6.0, 0.5)

func _topple(n: int) -> void:
	for c in columns:
		if n <= 0:
			return
		if c["down"]:
			continue
		n -= 1
		c["down"] = true
		var hold: Node3D = c["n"]
		var d: Vector3 = c["dir"]
		var from := hold.quaternion
		var to := Quaternion(d.cross(Vector3.DOWN).normalized(), deg_to_rad(84.0)) * from
		var at := hold.position
		if is_instance_valid(c["body"]):
			solids.erase(c["body"])
			c["body"].queue_free()
		var me := self
		var tw := create_tween()
		tw.tween_interval(0.15 + 0.7 * n)
		tw.tween_callback(func(): me.g.combat.sfx("stone_shift", at, 4.0, 0.7))
		tw.tween_method(func(x: float): hold.quaternion = from.slerp(to, x), 0.0, 1.0, 1.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			for k in 5:
				me.g.combat.fx.burst("dust", at + d * (1.0 + k * 1.4), Vector3.UP, 2.6)
				me.g.combat.fx.burst("stone", at + d * (1.0 + k * 1.4), Vector3.UP, 1.8)
			me.g.combat.sfx("slam", at + d * 4.0, 4.0, 0.55)
			me.g.cam_shake = maxf(me.g.cam_shake, 0.7))

## It ran into the ruins: the nearest standing column goes over, away from it.
func break_column(p: Vector3, d: Vector3) -> void:
	var best = null
	for c in columns:
		if not c["down"] and (best == null or (c["n"] as Node3D).position.distance_to(p) < (best["n"] as Node3D).position.distance_to(p)):
			best = c
	if best == null or (best["n"] as Node3D).position.distance_to(p) > 9.0:
		return
	best["dir"] = (d * Vector3(1, 0, 1)).normalized()
	columns.erase(best)
	columns.push_front(best)
	_topple(1)

func _tick_giants(delta: float) -> void:
	for e in giants:
		if float(e["want"]) > float(e["up"]) and float(e["wait"]) > 0.0:
			e["wait"] = float(e["wait"]) - delta
			continue
		var was: float = e["up"]
		e["up"] = move_toward(was, float(e["want"]), delta * (0.42 if float(e["want"]) > 0.5 else 0.11))
		var u: float = e["up"]
		var n: Node3D = e["n"]
		n.visible = u > 0.01
		if not n.visible:
			continue
		var moving := absf(u - was) > 0.00001
		e["lash"] = move_toward(float(e.get("lash", 0.0)), 0.5 if moving and stage != "after" else 0.22 if stage == "last_root" else 0.0, delta * 0.9)
		_born(n as GeometryInstance3D, 1.0 - pow(1.0 - u, 1.6), e["lash"])
		if u != was and randf() < delta * 7.0 and stage != "after":
			g.combat.fx.burst("dust", e["at"], Vector3.UP, 2.6)
			g.combat.fx.burst("stone", e["at"], Vector3.UP, 1.6)

## It is over. The roots go down slowly and the basin comes back.
func after(gave: bool) -> void:
	offered = gave
	stage = "after"
	t = 0.0
	for w in tides:
		(w["n"] as Node).queue_free()
	tides.clear()
	for e in giants:
		e["want"] = 0.0
	for s in solids:
		if is_instance_valid(s):
			s.queue_free()
	solids.clear()
	for n in nodes:
		create_tween().tween_property(n["root"], "position:y", FLOOR - 3.0, 5.0)
	heal = 0.0
	spores.emitting = false
	leaves.emitting = false
	_flowers()

func _flowers() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 12
	var o: Vector3 = g.monarch.body_root.global_position if g.monarch != null and is_instance_valid(g.monarch.body_root) else SEAT
	for i in 34:
		var an := rnd.randf() * TAU
		var r := 1.8 + 8.0 * sqrt(rnd.randf()) if offered else 2.0 + 5.0 * sqrt(rnd.randf())
		if not offered and i > 15:
			break
		var kind := i % 3
		var m := _mi(_once("flower%d" % (i % 4), func(): return Art._spire_mesh(rnd, 5)), Art.mat(["petal_pale", "petal_violet", "petal_ember"][kind]))
		m.position = Vector3(o.x + sin(an) * r, FLOOR, o.z + cos(an) * r)
		m.scale = Vector3.ONE * 0.01
		m.rotation.y = rnd.randf() * TAU
		create_tween().tween_property(m, "scale", Vector3.ONE * rnd.randf_range(0.7, 1.2), 2.2).set_delay(3.0 + r * 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var shaft := SpotLight3D.new()      # the first daylight the floor has had
	shaft.light_color = Color("#ffe6b0")
	shaft.spot_range = 34.0
	shaft.spot_angle = 24.0
	shaft.light_energy = 0.0
	add_child(shaft)
	shaft.look_at_from_position(o + Vector3(5.0, 24.0, 7.0), o, Vector3.UP)
	create_tween().tween_property(shaft, "light_energy", 5.0, 6.0).set_delay(2.0)

func _process(delta: float) -> void:
	if not _jobs.is_empty():
		_a_little()
		return
	if g == null or not is_instance_valid(g.player):
		return
	clock += delta
	t += delta
	_tick_giants(delta)
	_tick_nodes(delta)
	_tick_tides(delta)
	_tick_spears(delta)
	var quiet := 0.0
	match stage:
		"asleep":
			var p: Vector3 = g.player.global_position
			var near := clampf(1.0 - (Vector2(p.x - SEAT.x, p.z - SEAT.z).length() - 14.0) / 16.0, 0.0, 1.0) if p.y < FLOOR + 8.0 else 0.0
			quiet = near
			leaves.emitting = near > 0.25
			heart.light_energy = near * near * (1.5 + 0.5 * sin(clock * 2.4))
			var tight := near * (0.5 + 0.5 * sin(clock * 0.9))
			for i in binds.size():      # they draw in round it as he comes
				var b := binds[i] as Node3D
				if b is MeshInstance3D:
					_born(b, 1.0 + 0.05 * tight, 0.10 * near * absf(sin(clock * 0.7 + i)))
			if near > 0.35 and randf() < delta * 0.5:
				g.combat.sfx("root_creak", SEAT, -2.0 + 6.0 * near, randf_range(0.7, 1.1))
				g.combat.fx.burst("dust", SEAT + Vector3(randf_range(-3, 3), 0.1, randf_range(-3, 3)), Vector3.UP, 1.2)
		"rising":
			quiet = 1.0
		"awake", "broken", "last_root":
			quiet = 0.6
		"after":
			quiet = 1.0 - smoothstep(5.0, 11.0, t)
			heal = move_toward(heal, 1.0, delta / 9.0)
			if t > 8.0 and t < 40.0 and randf() < delta * 0.7:
				g.combat.sfx("birdsong", C + Vector3(randf_range(-18, 18), 14.0, randf_range(-18, 18)), -4.0, randf_range(0.9, 1.25))
			if is_instance_valid(g.vareth):
				var gm: ShaderMaterial = g.vareth.terrain.ground_material
				if gm != null:
					gm.set_shader_parameter("heal_a", Vector4(C.x, C.z - 8.0, 30.0, smoothstep(0.0, 1.0, heal) * (1.0 if offered else 0.6)))
	hush = move_toward(hush, quiet, delta * 0.5)
	if g.ambience_player != null and is_instance_valid(g.ambience_player):
		g.ambience_player.volume_db = _amb() - 26.0 * hush

var _amb0 := INF
func _amb() -> float:
	if _amb0 == INF:
		_amb0 = g.ambience_player.volume_db
	return _amb0

func _exit_tree() -> void:
	if g != null and is_instance_valid(g) and g.ambience_player != null and is_instance_valid(g.ambience_player) and _amb0 != INF:
		g.ambience_player.volume_db = _amb0
