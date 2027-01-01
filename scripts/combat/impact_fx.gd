extends Node3D
## Reusable combat effects, pooled (no per-hit node creation once warm):
##  burst(material, pos, dir, strength)  sparks / stone chips / bark splinters / blood / wisps / void shards
##  flash(pos, color, energy)            one short light pulse (pooled, at most a few live)
##  ring(pos, radius, color, dur)        ground shock ring
##  danger_disc(pos, radius, dur, red)   ground telegraph that fills toward detonation
## Sword trails are drawn by SwordTrail below (one ImmediateMesh ribbon).

const POOL_PER_KIND := 6
const PUFFS := ["spirit", "dust", "haze", "shade"]   # drawn by fx_smoke.gdshader

const KINDS := {
	# color_a (core), color_b (tail), amount, speed min/max, gravity, size min/max, life, spread, unshaded glow
	"metal": [Color("#fff2c0"), Color("#ff5a10"), 44, 3.5, 13.0, -17.0, 0.02, 0.05, 0.48, 62.0, true],
	"stone": [Color("#8d877b"), Color("#57534b"), 18, 2.5, 7.0, -16.0, 0.03, 0.085, 0.7, 60.0, false],
	"wood": [Color("#7a5a3a"), Color("#3e5a2c"), 20, 2.0, 6.0, -13.0, 0.04, 0.11, 0.65, 65.0, false],
	"flesh": [Color("#5a0d0d"), Color("#2a0606"), 14, 1.6, 5.0, -15.0, 0.03, 0.07, 0.5, 50.0, false],
	"blood": [Color("#b80c0c"), Color("#5a0505"), 72, 1.2, 6.8, -12.0, 0.010, 0.036, 0.8, 34.0, false],
	"ink": [Color("#060608"), Color("#101014"), 30, 3.0, 12.0, -7.0, 0.025, 0.085, 0.55, 58.0, false],
	"chalk": [Color("#f2f1ec"), Color("#d8d8d4"), 16, 3.0, 11.0, -6.0, 0.018, 0.06, 0.42, 62.0, false],
	"spirit": [Color("#d8f4ff"), Color("#6aa8c8"), 22, 0.8, 3.2, 2.5, 0.05, 0.12, 0.8, 120.0, true],
	"void": [Color("#e0b0ff"), Color("#3a0a5a"), 26, 3.0, 9.0, -4.0, 0.04, 0.10, 0.55, 90.0, true],
	"ichor": [Color("#1d4a9c"), Color("#0a1638"), 80, 1.6, 7.4, -12.0, 0.014, 0.048, 0.9, 38.0, false],
	"sap": [Color("#b06a14"), Color("#4a2606"), 80, 1.4, 6.6, -12.0, 0.014, 0.046, 0.9, 38.0, false],
	"ichor_light": [Color("#cfe2ff"), Color("#5a86ff"), 16, 0.8, 2.6, 1.2, 0.02, 0.05, 1.3, 80.0, true],
	"frost": [Color("#e8fbff"), Color("#7ac8f0"), 20, 2.0, 6.0, -6.0, 0.03, 0.08, 0.6, 80.0, true],
	"amber": [Color("#ffd27a"), Color("#c8601a"), 20, 2.0, 6.5, -9.0, 0.03, 0.08, 0.6, 70.0, true],
	"plate": [Color("#3a3d46"), Color("#15161a"), 12, 2.4, 7.5, -17.0, 0.03, 0.10, 0.9, 58.0, false],      # flakes of dark iron
	"dust": [Color("#8d7f6a", 0.8), Color("#6e6353"), 13, 1.0, 3.4, -0.5, 0.45, 1.15, 0.85, 82.0, false],
	"haze": [Color("#453f37", 0.7), Color("#332e28"), 11, 0.5, 2.2, 0.10, 2.0, 4.2, 1.7, 85.0, false],      # what hangs over broken stone
	# Second layers, thrown by burst() itself: embers that hang in the air, shadow that rolls off a void blow.
	"ember": [Color("#ffc060"), Color("#ff3a08"), 9, 0.6, 3.4, 1.1, 0.018, 0.04, 1.25, 110.0, true],
	"shade": [Color(0.022, 0.016, 0.024, 0.9), Color(0.008, 0.004, 0.008), 12, 0.8, 3.6, 0.7, 0.8, 2.0, 0.8, 110.0, false],
}

var _pools: Dictionary = {}
var _next: Dictionary = {}
var _lights: Array[OmniLight3D] = []
var _light_t: Array[float] = []
var _light_e: Array[float] = []
var _rings: Array[Dictionary] = []
var _discs: Array[Dictionary] = []
var _ring_mesh: ArrayMesh
var quality := 1.0   # scales particle counts (low settings)

func _ready() -> void:
	name = "CombatFX"
	_ring_mesh = _make_ring_mesh(56)
	for i in range(3):
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 4.5
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)
		_light_t.append(0.0)
		_light_e.append(0.0)

func _mat_for(kind: String) -> Material:
	if kind in PUFFS:
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://assets/shaders/fx_smoke.gdshader")
		sm.set_shader_parameter("density", {"dust": 0.55, "haze": 0.36, "spirit": 0.55, "shade": 1.0}[kind])
		if kind in ["dust", "haze"]:
			sm.set_shader_parameter("clear", Vector2(2.3, 4.6))   # thin between the lens and Kael's back
		if kind == "shade":
			sm.set_shader_parameter("torn", 1.0)
		if kind not in ["dust", "haze"]:
			sm.set_shader_parameter("rim_tint", (Color("#a060ff") if not inky() else Color("#ff3040")) if kind == "shade" else Color("#d8f4ff"))
			sm.set_shader_parameter("rim_power", 0.3 if kind == "shade" else 1.6)
		return sm
	var k: Array = KINDS[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	if kind in ["ink", "chalk"]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.disable_fog = true
	elif bool(k[10]):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(2.4, 1.35, 0.6) if kind in ["metal", "ember"] else Color(1.2, 0.55, 2.6) if kind == "void" else Color(2.2, 2.2, 2.2)   # hot enough to bloom
	else:
		m.vertex_color_is_srgb = true      # or bark and stone fly off as white paper
		m.roughness = 0.2 if kind in ["blood", "ichor", "sap"] else 0.9
	return m

const Wounds := preload("res://scripts/combat/wounds.gd")
var wounds: Node
const Gore := preload("res://scripts/combat/gore.gd")
var gore: Node3D
var game

func _make_emitter(kind: String) -> CPUParticles3D:
	var k: Array = KINDS[kind]
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(4, int(float(k[2]) * quality))
	p.lifetime = float(k[8])
	p.local_coords = false
	var mesh: Mesh
	if kind in PUFFS:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mesh = q
	elif kind in ["metal", "frost", "amber", "void", "ember"]:
		var b := BoxMesh.new()
		b.size = Vector3(0.13, 5.5, 0.13) if kind == "metal" else Vector3(0.6, 0.9, 0.6) if kind == "ember" else Vector3(0.11, 2.4, 0.11)   # streak: stretched along its velocity
		mesh = b
		p.particle_flag_align_y = true
	elif kind in ["blood", "ichor", "sap"]:
		var drop := SphereMesh.new()
		drop.radius = 0.5
		drop.height = 2.2
		drop.radial_segments = 6
		drop.rings = 3
		mesh = drop
		p.particle_flag_align_y = true
	elif kind in ["ink", "chalk"]:       # a fleck off a brush: long, flat, pointed at both ends
		var fl := PrismMesh.new()
		fl.left_to_right = 0.7
		fl.size = Vector3(0.45, 3.4, 0.08)
		mesh = fl
		p.particle_flag_align_y = true
	else:
		var b2 := PrismMesh.new()       # a splinter, not a die
		b2.left_to_right = 0.2
		b2.size = Vector3(1.3, 1.0, 0.6)
		mesh = b2
	(mesh as PrimitiveMesh).material = _mat_for(kind)
	if inky() and kind == "void":      # the power in him burns red in the ink
		k = [Color("#ffd0c8"), Color("#7a0410")] + k.slice(2)
		((mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color = Color(2.6, 0.42, 0.40)
	p.mesh = mesh
	p.direction = Vector3.UP
	p.spread = float(k[9])
	p.initial_velocity_min = float(k[3])
	p.initial_velocity_max = float(k[4])
	p.gravity = Vector3(0.0, float(k[5]), 0.0)
	p.scale_amount_min = float(k[6])
	p.scale_amount_max = float(k[7])
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.damping_min = 1.0
	p.damping_max = 3.0
	if kind in PUFFS:
		p.anim_offset_min = 0.0   # the shader turns this into a different cloud for each puff
		p.anim_offset_max = 1.0
	var grad := Gradient.new()
	grad.set_color(0, k[0])
	grad.set_color(1, Color(k[1], 0.0))
	p.color_ramp = grad
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0 if kind not in PUFFS else 0.6 if kind == "haze" else 0.35))      # dust opens out, chips burn down
	curve.add_point(Vector2(1.0, 0.2 if kind not in PUFFS else 1.0))
	p.scale_amount_curve = curve
	add_child(p)
	return p

func burst(kind: String, pos: Vector3, dir: Vector3, strength: float = 1.0) -> void:
	if not KINDS.has(kind):
		kind = "flesh"
	if kind in ["flesh", "ichor", "sap"]:
		if Gore.on() and game != null:
			if gore == null:
				gore = Gore.new()
				gore.g = game
				add_child(gore)
			if wounds == null:
				wounds = Wounds.new()
				wounds.g = game
				wounds.fx = self
				add_child(wounds)
			wounds.cut(pos, dir, strength, kind)
			gore.spill(pos, dir, strength, Gore.RED if kind == "flesh" else Gore.SAP if kind == "sap" else Gore.SKY)
			kind = "blood" if kind == "flesh" else kind
		else:
			kind = "dust"
			strength *= 0.6
	_throw(kind, pos, dir, strength)

## A beat of it out of a wound already made.
func spurt(kind: String, pos: Vector3, dir: Vector3, k: float) -> void: _throw(kind, pos, dir, k)

func _throw(kind: String, pos: Vector3, dir: Vector3, strength: float) -> void:
	if kind == "dust" and game != null and game.current_encounter == "gatebreaker" and preload("res://scripts/combat/feel.gd").on(game):
		kind = "haze"
	if not _pools.has(kind):
		var arr: Array = []
		for i in range(POOL_PER_KIND):
			arr.append(_make_emitter(kind))
		_pools[kind] = arr
		_next[kind] = 0
	var pool: Array = _pools[kind]
	var idx: int = _next[kind]
	_next[kind] = (idx + 1) % pool.size()
	var p: CPUParticles3D = pool[idx]
	p.global_position = pos
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	p.direction = d
	var k: Array = KINDS[kind]
	p.initial_velocity_min = float(k[3]) * (0.7 + 0.3 * strength)
	p.initial_velocity_max = float(k[4]) * (0.7 + 0.5 * strength)
	p.amount = maxi(4, int(float(k[2]) * clampf(strength, 0.4, 2.0) * (0.6 if kind == "metal" else 1.0) * quality))
	p.restart()
	p.emitting = true
	if kind == "metal" and strength >= 1.0:
		burst("ember", pos, d + Vector3.UP * 0.6, strength)
	elif kind == "void" and strength >= 0.9:
		burst("shade", pos, d, strength)

## Broken ground: cracks that open outward from a heavy blow, glow, cool and fade. Follows the floor.
const MAX_CRACKS := 6
var _cracks: Array[Node3D] = []

func crack(pos: Vector3, radius: float, hot: Color) -> void:
	_cracks = _cracks.filter(func(n): return is_instance_valid(n))
	if _cracks.size() >= MAX_CRACKS:
		_cracks.pop_front().queue_free()
	var space := get_world_3d().direct_space_state
	var n := 9 if quality > 0.6 else 5
	var ys: Array[float] = []
	for iy in range(n):
		for ix in range(n):
			var c := pos + Vector3((float(ix) / (n - 1) * 2.0 - 1.0) * radius, 0.0, (float(iy) / (n - 1) * 2.0 - 1.0) * radius)
			var q := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.7, c + Vector3.DOWN * 1.2, 1)
			var hit := space.intersect_ray(q)
			var y: float = (hit["position"] as Vector3).y if not hit.is_empty() and not hit["collider"] is CharacterBody3D else pos.y
			ys.append(y - pos.y + 0.035)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iy in range(n):
		for ix in range(n):
			var uv := Vector2(float(ix), float(iy)) / float(n - 1)
			st.set_uv(uv)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3((uv.x * 2.0 - 1.0) * radius, ys[iy * n + ix], (uv.y * 2.0 - 1.0) * radius))
	for iy in range(n - 1):
		for ix in range(n - 1):
			var i := iy * n + ix
			for j in [i, i + 1, i + n, i + 1, i + n + 1, i + n]:
				st.add_index(j)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fx_crack.gdshader")
	m.set_shader_parameter("hot", hot)
	m.set_shader_parameter("seed", randf() * 90.0)
	m.set_shader_parameter("open", 0.25)
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos
	_cracks.append(mi)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_method(func(v: float): m.set_shader_parameter("open", v), 0.25, 1.0, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): m.set_shader_parameter("heat", v), 1.0, 0.0, 1.1).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, 1.6).set_delay(3.0)
	tw.chain().tween_callback(mi.queue_free)

func flash(pos: Vector3, color: Color, energy: float = 2.5, rng: float = 4.5) -> void:
	var best := 0
	for i in range(_lights.size()):
		if _light_t[i] <= 0.0:
			best = i
			break
		if _light_t[i] < _light_t[best]:
			best = i
	var l := _lights[best]
	l.global_position = pos
	l.light_color = color
	l.omni_range = rng
	energy *= 0.55
	l.light_energy = energy
	l.visible = true
	_light_t[best] = 0.14
	_light_e[best] = energy

func _make_ring_mesh(segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var i0 := Vector3(cos(a0), 0.0, sin(a0)) * 0.94
		var o0 := Vector3(cos(a0), 0.0, sin(a0))
		var i1 := Vector3(cos(a1), 0.0, sin(a1)) * 0.94
		var o1 := Vector3(cos(a1), 0.0, sin(a1))
		for v in [i0, o0, o1, i0, o1, i1]:
			st.set_uv(Vector2(0.0, 0.0))
			st.add_vertex(v)
	return st.commit()

func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m

func ring(pos: Vector3, radius: float, color: Color, dur: float = 0.35) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh
	mi.material_override = _glow_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.06
	_rings.append({"node": mi, "t": 0.0, "dur": dur, "r": radius, "c": color})

## A ground disc that fills toward its edge as detonation nears. Returns the node; free_disc() or
## it frees itself after `dur`.
func danger_disc(pos: Vector3, radius: float, dur: float, red: bool = true) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos + Vector3.UP * 0.05
	var col := Color("#ff4a30") if red else Color("#f0c040")
	var edge := MeshInstance3D.new()
	edge.mesh = _ring_mesh
	edge.material_override = _glow_mat(Color(col, 0.6))
	edge.scale = Vector3.ONE * radius
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(edge)
	var fill := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 28
	fill.mesh = disc
	fill.material_override = _glow_mat(Color(col, 0.1))
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fill)
	_discs.append({"node": root, "fill": fill, "t": 0.0, "dur": dur, "r": radius, "red": red})
	return root

# ------------------------------------------------------------------------------------------------
# Drawn light: spark lines along a cut, star flares for tells, ribbons of torn air. All are quads
# from one small pool; none of them reads the screen, so they look the same in every renderer.
# ------------------------------------------------------------------------------------------------
var _quads: Array = []        # {"n", "t", "dur", "a", "from", "to", "follow", "off", "c", "spin"}
static var _tex: Dictionary = {}
const HOT := 3.2

static func _sprite(kind: String) -> Texture2D:
	if _tex.has(kind):
		return _tex[kind]
	var w := 128
	var h := 128 if kind == "star" else 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var u := (float(x) + 0.5) / w * 2.0 - 1.0
			var v := (float(y) + 0.5) / h * 2.0 - 1.0
			var a := 0.0
			if kind == "star":
				var r := sqrt(u * u + v * v)
				a = pow(maxf(0.0, 1.0 - r * 1.9), 2.0) * 1.3
				a += pow(maxf(0.0, 1.0 - absf(v) * 26.0), 2.0) * pow(maxf(0.0, 1.0 - absf(u)), 1.4)
				a += pow(maxf(0.0, 1.0 - absf(u) * 26.0), 2.0) * pow(maxf(0.0, 1.0 - absf(v) * 1.25), 1.6)
				for k in [0.78, -0.78, 0.42, -0.42]:
					var pu: float = u * cos(k) - v * sin(k)
					var pv: float = u * sin(k) + v * cos(k)
					a += 0.5 * pow(maxf(0.0, 1.0 - absf(pv) * 34.0), 2.0) * pow(maxf(0.0, 1.0 - absf(pu) * 1.8), 2.0)
			else:
				# A blade of light: brightest a third of the way in, needle ends.
				var along := pow(maxf(0.0, 1.0 - absf(u)), 0.7)
				a = along * pow(maxf(0.0, 1.0 - absf(v) / maxf(along * 0.8, 0.02)), 1.6)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	_tex[kind] = ImageTexture.create_from_image(img)
	return _tex[kind]

func _quad(kind: String) -> MeshInstance3D:
	for q in _quads:
		if float(q["t"]) >= float(q["dur"]) and not q.has("busy"):
			q["busy"] = true
			var n := q["n"] as MeshInstance3D
			(n.material_override as StandardMaterial3D).albedo_texture = _sprite(kind)
			_quads.erase(q)
			return n
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	mi.mesh = qm
	var m := _glow_mat(Color.WHITE)
	m.albedo_texture = _sprite(kind)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX   # over-bright instead of added: it has to read in full sun
	m.no_depth_test = false
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _show_quad(mi: MeshInstance3D, pos: Vector3, angle: float, from: Vector2, to: Vector2, col: Color, dur: float, on_top: bool, follow: Node3D = null) -> void:
	mi.visible = true
	(mi.material_override as StandardMaterial3D).no_depth_test = on_top
	_quads.append({"n": mi, "t": 0.0, "dur": dur, "pos": pos, "ang": angle, "from": from, "to": to, "c": col, "follow": follow, "off": pos - follow.global_position if follow != null else Vector3.ZERO})
	_place_quad(_quads[_quads.size() - 1])

func _place_quad(q: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var k := clampf(float(q["t"]) / float(q["dur"]), 0.0, 1.0)
	var sz := (q["from"] as Vector2).lerp(q["to"], 1.0 - (1.0 - k) * (1.0 - k))
	var p: Vector3 = q["pos"]
	if q["follow"] != null and is_instance_valid(q["follow"]):
		p = (q["follow"] as Node3D).global_position + (q["off"] as Vector3)
	var b := cam.global_transform.basis.orthonormalized() * Basis(Vector3.BACK, float(q["ang"]))
	(q["n"] as MeshInstance3D).global_transform = Transform3D(b * Basis.from_scale(Vector3(maxf(sz.x, 0.01), maxf(sz.y, 0.01), 1.0)), p)
	var c: Color = q["c"]
	((q["n"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(c.r * HOT, c.g * HOT, c.b * HOT, c.a * (1.0 - k * k))

## The line of light a blade throws where it bites: one long streak along the cut, thinner ones off it.
static func inky() -> bool: return not OS.get_cmdline_user_args().has("--no-ink")
var ink = null            # ink.gd draws the cuts when it is on
func slash_flare(pos: Vector3, deg: float, strength: float, col: Color = Color(1.0, 0.86, 0.6)) -> void:
	if ink != null:
		ink.line(pos, deg, strength, col)
		return
	var n := 3 if strength < 1.3 else 5
	for i in range(n if quality > 0.6 else 1):
		var a := deg_to_rad(deg + (randf_range(-7.0, 7.0) if i == 0 else randf_range(-38.0, 38.0)))
		var l := (1.9 if i == 0 else randf_range(0.6, 1.2)) * strength
		var off := Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), randf_range(-0.12, 0.12)) * i
		_show_quad(_quad("line"), pos + off, a, Vector2(l * 0.35, 0.16 * strength if i == 0 else 0.07), Vector2(l, 0.03), Color(col, 0.95 if i == 0 else 0.7), 0.16 + 0.03 * i, false)
	_show_quad(_quad("star"), pos, randf() * 0.4, Vector2(0.25, 0.25) * strength, Vector2(0.62, 0.5) * strength, Color(1.0, 0.92, 0.8, 0.5), 0.07, false)

## The warning: gold = turn it aside, red = get out. Sits on the attacker and drags a line across the view.
func star(pos: Vector3, col: Color, size: float, dur: float, follow: Node3D = null) -> void:
	size = minf(size, 1.5)      # a glint on the attacker, not a sun in front of it
	_show_quad(_quad("star"), pos, 0.0, Vector2(size * 0.4, size * 0.4), Vector2(size * 1.25, size), col, dur, true, follow)
	_show_quad(_quad("line"), pos, 0.0, Vector2(size * 0.5, 0.09), Vector2(size * 1.7, 0.03), Color(col, 0.7), dur, true, follow)

## Torn air round a body: two open rings that widen and thin.
func ribbons(pos: Vector3, col: Color, radius: float, dur: float) -> void:
	for i in range(4 if quality > 0.6 else 2):
		var mi := MeshInstance3D.new()
		mi.mesh = _arc_mesh()
		mi.material_override = _glow_mat(col)
		(mi.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = pos + Vector3.UP * (-0.35 + 0.35 * i)
		mi.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
		var tw := mi.create_tween().set_parallel(true)
		mi.scale = Vector3.ONE * radius * 0.45
		tw.tween_property(mi, "scale", Vector3(radius, radius * 0.5, radius) * (1.0 + 0.18 * i), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation:y", mi.rotation.y + 3.6, dur)
		tw.tween_property(mi.material_override, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)

static var _arc: ArrayMesh
static func _arc_mesh() -> ArrayMesh:
	if _arc != null:
		return _arc
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(41):
		var u := float(i) / 40.0
		var a := u * 4.6
		var w := sin(u * PI) * 0.035
		var r := 1.0 + 0.1 * u
		for s in [-1.0, 1.0]:
			st.set_color(Color(1, 1, 1, sin(u * PI)))
			st.add_vertex(Vector3(cos(a) * r, s * w + 0.22 * (u - 0.5), sin(a) * r))
	_arc = st.commit()
	return _arc

## The Shadow Burst's body: torn sheets of shadow thrown outward along the ground and curling up at
## the rim, eaten from behind, with embers of the fragment's colour along the tears. Two meshes, one
## material each, no particles.
static var _skirt: ArrayMesh
static func _skirt_mesh() -> ArrayMesh:
	if _skirt != null:
		return _skirt
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [Vector2(0.1, 0.02), Vector2(0.45, 0.03), Vector2(0.75, 0.09), Vector2(0.93, 0.22), Vector2(1.0, 0.42), Vector2(0.97, 0.62)]
	var segs := 48
	for i in range(segs):
		for j in range(prof.size() - 1):
			for v in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(v[0]) / segs
				var q: Vector2 = prof[v[1]]
				st.set_uv(Vector2(float(v[0]) / segs, float(v[1]) / (prof.size() - 1)))
				st.add_vertex(Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
	_skirt = st.commit()
	return _skirt

func shroud(pos: Vector3, radius: float, dur: float, col: Color, height: float = 1.0) -> void:
	for i in range(2 if quality > 0.6 else 1):
		var mi := MeshInstance3D.new()
		mi.mesh = _skirt_mesh()
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/fx_shroud.gdshader")
		m.set_shader_parameter("rim", col)
		m.set_shader_parameter("seed", randf() * 40.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = pos + Vector3.UP * (0.05 + 0.04 * i)
		mi.rotation.y = randf() * TAU
		var big := Vector3(radius, radius * (0.42 + 0.3 * i) * height, radius) * (1.0 - 0.28 * i)
		mi.scale = big * 0.22
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "scale", big, dur * 0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation:y", mi.rotation.y + (0.5 if i == 0 else -0.7), dur)
		tw.tween_method(func(v: float): m.set_shader_parameter("age", v), 0.0, 1.0, dur * (1.0 + 0.15 * i))
		tw.chain().tween_callback(mi.queue_free)

## Darkness left lying on the ground.
func void_field(pos: Vector3, radius: float, dur: float) -> Node3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * 2.0
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/void_field.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.07
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * radius, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.1, dur - 1.0))
	tw.tween_method(func(v): m.set_shader_parameter("fade", v), 1.0, 0.0, 0.65)
	tw.tween_callback(mi.queue_free)
	return mi

func _tick_quads(delta: float) -> void:
	for q in _quads:
		if float(q["t"]) >= float(q["dur"]):
			continue
		q["t"] = float(q["t"]) + delta
		_place_quad(q)
		if float(q["t"]) >= float(q["dur"]):
			(q["n"] as Node3D).visible = false

func _process(delta: float) -> void:
	_tick_quads(delta)
	for i in range(_lights.size()):
		if _light_t[i] > 0.0:
			_light_t[i] -= delta
			_lights[i].light_energy = _light_e[i] * clampf(_light_t[i] / 0.14, 0.0, 1.0)
			if _light_t[i] <= 0.0:
				_lights[i].visible = false
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["t"] = float(r["t"]) + delta
		var k := float(r["t"]) / float(r["dur"])
		var node: MeshInstance3D = r["node"]
		if k >= 1.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_rings.remove_at(i)
			continue
		node.scale = Vector3.ONE * lerpf(0.3, float(r["r"]), 1.0 - (1.0 - k) * (1.0 - k))
		var c: Color = r["c"]
		(node.material_override as StandardMaterial3D).albedo_color = Color(c, (1.0 - k) * c.a)
	for i in range(_discs.size() - 1, -1, -1):
		var d: Dictionary = _discs[i]
		d["t"] = float(d["t"]) + delta
		var node2: Node3D = d["node"]
		var k2 := float(d["t"]) / float(d["dur"])
		if k2 >= 1.0 or not is_instance_valid(node2):
			if is_instance_valid(node2):
				node2.queue_free()
			_discs.remove_at(i)
			continue
		var fill: MeshInstance3D = d["fill"]
		fill.scale = Vector3(float(d["r"]) * k2, 1.0, float(d["r"]) * k2)

# ------------------------------------------------------------------------------------------------
class SwordTrail extends MeshInstance3D:
	## Ribbon between the hilt and the tip over the last few frames, fading at the tail.
	var points: Array = []     # [hilt, tip, age]
	var max_age := 0.13
	var active := false
	var color := Color(0.95, 0.93, 0.86, 0.55)
	var weight := 0.0         # 0 a quick cut, 1 a heavy one: how much of the sweep is seen
	var ribbon := false       # the whole blade leaves it, from the guard to the point, and it starts at the blade itself
	var _u := 0.0
	var dark := 0.0           # 1 when the fragment is in the blade: a black cut with a burning edge
	var _im := ImmediateMesh.new()
	var _mat := ShaderMaterial.new()
	var _travel := 0.0

	func _init() -> void:
		mesh = _im
		_mat.shader = preload("res://assets/shaders/fx_trail.gdshader")
		_mat.set_shader_parameter("inked", 0.0 if OS.get_cmdline_user_args().has("--no-ink") else 1.0)
		material_override = _mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true

	func push(hilt: Vector3, tip: Vector3) -> void:
		if ribbon:      # the body is posed once a picture, not once a tick: the same place twice is a kink
			if not points.is_empty() and tip.distance_to(points[0][1]) < 0.004 and hilt.distance_to(points[0][0]) < 0.004:
				return
			if not active and points.is_empty():
				return
			_u = move_toward(_u, 1.0 if active else 0.0, 0.34)
		if active:
			if not points.is_empty():
				_travel += tip.distance_to(points[0][1])
			points.push_front([hilt, tip, 0.0, _travel])

	func tick(delta: float) -> void:
		for p in points:
			p[2] = float(p[2]) + delta
		while not points.is_empty() and float(points[points.size() - 1][2]) > max_age:
			points.pop_back()
		_im.clear_surfaces()
		if points.size() < 2:
			return
		_mat.set_shader_parameter("weight", weight)
		_mat.set_shader_parameter("ribbon", 1.0 if ribbon else 0.0)
		_mat.set_shader_parameter("dark", dark)
		# The tip's path as a curve (the blade turns between frames, it does not slide), drawn as a hot
		# thin edge with a faint wash of air behind it.
		var rows: Array = []
		var n := points.size()
		for i in range(n - 1):
			var p0: Array = points[maxi(i - 1, 0)]
			var p1: Array = points[i]
			var p2: Array = points[i + 1]
			var p3: Array = points[mini(i + 2, n - 1)]
			var many := 10 if ribbon else 4
			for s in range(many):
				var u := float(s) / float(many)
				var h := (p1[0] as Vector3).cubic_interpolate(p2[0], p0[0], p3[0], u)
				var t := (p1[1] as Vector3).cubic_interpolate(p2[1], p0[1], p3[1], u)
				if ribbon:      # the point swings round the hand: it never cuts the corner
					var reach := lerpf((p1[0] as Vector3).distance_to(p1[1]), (p2[0] as Vector3).distance_to(p2[1]), u)
					var a1 := ((p1[1] as Vector3) - (p1[0] as Vector3)).normalized()
					var a2 := ((p2[1] as Vector3) - (p2[0] as Vector3)).normalized()
					t = h + ((t - h).normalized().slerp(a1.slerp(a2, u) if a1.dot(a2) > -0.95 else a1, 0.5)) * reach
				rows.append([h, t, lerpf(float(p1[2]), float(p2[2]), u), lerpf(float(p1[3]), float(p2[3]), u)])
		rows.append(points[n - 1])
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(rows.size() - 1):
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			# Still blade, no trail: brightness follows how fast the tip moves.
			var sp := clampf((a[1] as Vector3).distance_to(b[1]) / 0.06, 0.0, 1.0)
			var c := Color(color, color.a * sp)
			var ua := clampf(float(a[2]) / max_age, 0.0, 1.0)
			var ub := clampf(float(b[2]) / max_age, 0.0, 1.0)
			for v in [[a, 0.0, ua], [a, 1.0, ua], [b, 1.0, ub], [a, 0.0, ua], [b, 1.0, ub], [b, 0.0, ub]]:
				_im.surface_set_color(c)
				_im.surface_set_uv(Vector2(v[2], v[1]))
				_im.surface_set_uv2(Vector2(float(v[0][3]), 0.0))
				_im.surface_add_vertex((v[0][0] as Vector3).lerp(v[0][1], 0.10 + 0.90 * float(v[1]) if ribbon else 0.62 + 0.40 * float(v[1])))
		_im.surface_end()
