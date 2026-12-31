extends RefCounted
## What Kael throws, drawn for the full picture. The first prototype drew these for a screen of glyphs (thick flat glowing
## shapes); here they are his own sword and the fragment's shadow. Only looks: when a power hits, where and how hard
## stays with pixel_ascii_game.gd. `--old-ranged` brings the old drawings back.
##   T  shards of shadow      G  Varynth itself, thrown      R  a rend along the ground
##   E  seven black blades    X  the weight of the dark      Z  a hole in the air

const DRAWN := ["arcane", "boomerang", "wave", "storm", "gravity", "void"]
const REND := preload("res://assets/shaders/fx_rend.gdshader")
const SHADE := preload("res://assets/shaders/fx_shade_blade.gdshader")
const TRAIL := preload("res://assets/shaders/fx_trail.gdshader")
const UMBRAL := preload("res://assets/shaders/umbral.gdshader")

var c                          # kael_combat.gd
var g
var _meshes := {}
var _thrown: Node3D            # his hand's sword, put away while it flies
var _thrown_t := 0.0

static func off() -> bool:
	return OS.get_cmdline_user_args().has("--old-ranged")

func setup(combat) -> void:
	c = combat
	g = combat.g
	if not off() and is_instance_valid(g.fx3d):
		g.fx3d.painter = self

func hot() -> Color:
	return c.arts.color()

# ------------------------------------------------------------------ pieces
func _node(parent: Node, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _shader(sh: Shader, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	if sh == REND or sh == SHADE:
		m.set_shader_parameter("hot", hot())
	elif sh == UMBRAL:
		m.set_shader_parameter("edge", hot())
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

## A cut with a body: two sheets that part from one edge, swept back at the tips, so it reads from behind as well as from the side.
func rend_mesh() -> ArrayMesh:
	if _meshes.has("rend"):
		return _meshes["rend"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 32
	var rows := 5
	var at := func(u: float, v: float, up: float) -> Vector3:
		var a := lerpf(-1.12, 1.12, u)
		var full := pow(maxf(0.0, cos((u * 2.0 - 1.0) * PI * 0.5)), 0.7)
		return Vector3(sin(a), up * v * full * 0.34, (1.0 - cos(a)) * 0.9 + v * full * 0.85)
	for up in [1.0, -1.0]:
		for i in cols:
			for j in rows:
				var u0 := float(i) / cols
				var u1 := float(i + 1) / cols
				var v0 := float(j) / rows
				var v1 := float(j + 1) / rows
				for q in [[u0, v0], [u1, v0], [u1, v1], [u0, v0], [u1, v1], [u0, v1]]:
					st.set_uv(Vector2(q[0], q[1]))
					st.add_vertex(at.call(q[0], q[1], up))
	_meshes["rend"] = st.commit()
	return _meshes["rend"]

## A splinter of black glass, longer behind than before.
func shard_mesh() -> ArrayMesh:
	if _meshes.has("shard"):
		return _meshes["shard"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ring := []
	for i in 5:
		var a := TAU * i / 5.0
		ring.append(Vector3(cos(a) * (0.075 if i % 2 == 0 else 0.05), sin(a) * 0.055, 0.03 * (i % 3)))
	for i in 5:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 5]
		for v in [Vector3(0, 0, -0.34), q, p, Vector3(0, 0, 0.5), p, q]:
			st.add_vertex(v)
	st.generate_normals()
	_meshes["shard"] = st.commit()
	return _meshes["shard"]

## His sword as it is in his hand, laid along -Z about its middle. With `mat`, a shadow of it.
func sword(parent: Node, mat: Material = null) -> Node3D:
	var out := Node3D.new()
	parent.add_child(out)
	var grip: Node3D = g.get("sword_grip")
	if grip == null or not is_instance_valid(grip):
		var s := _node(out, shard_mesh(), mat if mat != null else _shader(SHADE))
		s.scale = Vector3.ONE * 1.6
		return out
	var copy: Node3D = grip.duplicate(0)
	out.add_child(copy)
	copy.visible = true
	copy.transform = Transform3D(Basis.from_scale(grip.global_basis.get_scale()), Vector3(0, 0, 0.5))
	if mat != null:
		for n in copy.find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).material_override = mat
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## A band of shadow through `pts` (newest first), turned to the lens, thinning to its tail.
func band(im: ImmediateMesh, pts: Array, width: float, a: float = 1.0) -> void:
	im.clear_surfaces()
	if pts.size() < 3 or a <= 0.01:
		return
	var eye: Vector3 = g.camera.global_position
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var p: Vector3 = pts[i]
		var along: Vector3 = (pts[maxi(i - 1, 0)] as Vector3) - (pts[mini(i + 1, pts.size() - 1)] as Vector3)
		var side := along.cross(eye - p)
		side = side.normalized() if side.length() > 0.0001 else Vector3.UP
		var f := float(i) / float(pts.size() - 1)
		for s in [-1.0, 1.0]:
			im.surface_set_uv(Vector2(f, s * 0.5 + 0.5))
			im.surface_set_color(Color(1, 1, 1, (1.0 - f) * a))
			im.surface_add_vertex(p + side * width * (1.0 - f * 0.85) * s)
	im.surface_end()

func _push(pts: Array, p: Vector3, most: int) -> void:
	pts.push_front(p)
	while pts.size() > most:
		pts.pop_back()

func _goal(inst: Dictionary) -> Vector3:
	var t = inst.get("foe")
	if t != null and t.alive():
		return c.aim_point(t)
	return (inst["target"] as Vector3) + Vector3.UP * 1.0

func _once(rig: Dictionary, k: String) -> bool:
	if rig["n"].has(k):
		return false
	rig["n"][k] = true
	return true

func _lit(rig: Dictionary, p: Vector3) -> void:
	rig["lp"] = p
	rig["has_lp"] = true

func _p(inst: Dictionary, frame: float) -> float:
	return g.fx3d._p_at(inst["p"] as Array, maxf(0.0, frame))

# ------------------------------------------------------------------ called by fx3d.gd
func build(inst: Dictionary, rig: Dictionary) -> bool:
	var kind := String(inst["kind"])
	if not kind in DRAWN:
		return false
	rig["pal"] = {"a": hot(), "b": hot().lerp(Color.WHITE, 0.35), "dark": Color.BLACK}
	inst["le"] = float(inst["le"]) * 0.55
	var root: Node3D = rig["root"]
	var n: Dictionary = rig["n"]
	root.global_position = Vector3.ZERO
	match kind:
		"arcane":
			var hand: Vector3 = c.off_hand()
			var shards := []
			for i in 5:
				var s := _node(root, shard_mesh(), _shader(SHADE, {"rim": 1.3}))
				var im := ImmediateMesh.new()
				_node(root, im, _shader(UMBRAL))
				shards.append({"n": s, "im": im, "pts": [], "roll": randf() * TAU, "wide": [-1.5, 1.5, -0.7, 0.7, 0.0][i], "high": [0.5, 0.5, 1.3, 1.3, 1.9][i], "there": false})
			n["shards"] = shards
			n["from"] = hand
			c.fx.burst("shade", hand, Vector3.UP, 0.5)
			c.fx.burst("void", hand, Vector3.UP, 0.6)
			c.sfx("void", hand, -4.0, 1.5)
		"boomerang":
			n["sword"] = sword(root)
			var im := ImmediateMesh.new()
			_node(root, im, _shader(TRAIL, {"weight": 1.0, "ribbon": 1.0}))
			n["im"] = im
			n["pts"] = []
			n["from"] = c._hilt()
			n["run"] = 0.0
			var grip = g.get("sword_grip")
			if grip != null and is_instance_valid(grip) and grip.visible:
				_thrown = grip
				_thrown_t = 0.0
				grip.visible = false
			c.sfx("swing_heavy", c._hilt(), 0.0, 1.15)
		"wave":
			var m := _shader(REND)
			var r := _node(root, rend_mesh(), m)
			r.visible = false
			n["rend"] = r
			n["m"] = m
			var im := ImmediateMesh.new()
			_node(root, im, _shader(UMBRAL))
			n["im"] = im
			n["pts"] = []
			n["puff"] = 0.0
		"storm":
			var blades := []
			var turn := randf() * TAU
			for i in 7:
				var m := _shader(SHADE, {"gone": 1.0, "rim": 1.4})
				var s := sword(root, m)
				var a := turn + TAU * i / 6.0
				var out := Vector3(cos(a), 0.0, sin(a)) * (1.15 + 0.35 * (i % 2)) if i < 6 else Vector3.ZERO
				blades.append({"n": s, "m": m, "off": out, "high": 6.6 + 0.7 * (i % 3), "at": 41.0 + i * 1.5, "yaw": randf() * TAU, "lean": out * 0.16, "big": 2.7 if i < 6 else 4.0, "down": false, "spot": Vector3.ZERO})
			n["blades"] = blades
		"gravity":
			n["puff"] = 0.0
			var m := _shader(SHADE, {"rim": 5.0, "gone": 0.0})
			var ball := SphereMesh.new()
			ball.radius = 1.0
			ball.height = 2.0
			ball.radial_segments = 32
			ball.rings = 16
			n["ball"] = _node(root, ball, m)
			n["m"] = m
		"void":
			var ball := SphereMesh.new()
			ball.radius = 1.0
			ball.height = 2.0
			ball.radial_segments = 32
			ball.rings = 16
			var m := _shader(SHADE, {"rim": 5.0, "gone": 0.0})
			n["ball"] = _node(root, ball, m)
			n["m"] = m
			var arms := []
			for i in 5:
				var im := ImmediateMesh.new()
				_node(root, im, _shader(UMBRAL))
				arms.append(im)
			n["arms"] = arms
			n["puff"] = 0.0
			n["from"] = c.off_hand()
	return true

func update(inst: Dictionary, rig: Dictionary, dt: float) -> bool:
	var kind := String(inst["kind"])
	if not kind in DRAWN:
		return false
	var fr := float(inst["t"]) * float(inst["fps"])
	match kind:
		"arcane": _shards(inst, rig, fr, dt)
		"boomerang": _sword_out(inst, rig, fr, dt)
		"wave": _rend(inst, rig, fr, dt)
		"storm": _blades(inst, rig, fr)
		"gravity": _weight(inst, rig, fr, dt)
		"void": _hole(inst, rig, fr, dt)
	return true

func _shards(inst: Dictionary, rig: Dictionary, fr: float, dt: float) -> void:
	var goal := _goal(inst)
	var from: Vector3 = rig["n"]["from"]
	var dir := (goal - from).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var i := 0
	for s in rig["n"]["shards"]:
		var p := _p(inst, fr - i * 1.3)
		i += 1
		var node: Node3D = s["n"]
		var pts: Array = s["pts"]
		if s["there"]:
			if not pts.is_empty():
				pts.pop_back()
			band(s["im"], pts, 0.10)
			continue
		var mid: Vector3 = from.lerp(goal, 0.32) + side * float(s["wide"]) + Vector3.UP * float(s["high"])
		var at: Vector3 = from.lerp(mid, p).lerp(mid.lerp(goal, p), p)
		var way: Vector3 = at - (pts[0] as Vector3) if not pts.is_empty() else dir
		if way.length() > 0.005:
			node.global_basis = Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT) * Basis(Vector3.BACK, float(s["roll"]) + fr * 0.5)
		node.global_position = at
		node.scale = Vector3.ONE * lerpf(0.5, 1.35, minf(1.0, fr / 6.0))
		_push(pts, at, 14)
		band(s["im"], pts, 0.10)
		if p >= 0.985:
			s["there"] = true
			node.visible = false
			c.fx.burst("void", goal, -way.normalized(), 0.9)
			c.fx.burst("shade", goal, -dir, 0.5)
			c.fx.flash(goal, hot(), 2.6, 3.5)
			c.sfx("hit_spirit", goal, -5.0, 0.9 + 0.09 * i)
	_lit(rig, from.lerp(goal, _p(inst, fr)))

func _sword_out(inst: Dictionary, rig: Dictionary, fr: float, dt: float) -> void:
	var n: Dictionary = rig["n"]
	var p := _p(inst, fr)
	var home: Vector3 = c._hilt()
	var goal := _goal(inst)
	var way := (goal - home) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP)
	var at := home.lerp(goal, p) + side * sin(p * PI) * minf(1.3, way.length() * 0.14) * (1.0 if fr <= 16.0 else -1.0)
	var s: Node3D = n["sword"]
	var back: bool = fr > 22.0 and p <= 0.06
	if back and _once(rig, "home"):
		s.visible = false
		_give_back()
		c.fx.burst("metal", home, Vector3.UP, 0.7)
		c.sfx("guard", home, -5.0, 1.3)
	var pts: Array = n["pts"]
	if not back:
		var spin := float(inst["t"]) * 25.0
		var lean := Basis(way.normalized() if way.length() > 0.1 else Vector3.FORWARD, 1.02)
		var big := lerpf(1.0, 2.1, smoothstep(0.0, 0.35, p))      # at arm's length his own sword; far off still a sword
		s.global_transform = Transform3D(lean * Basis(Vector3.UP, spin) * Basis.from_scale(Vector3.ONE * big), at)
		# Where the point has just been, several times a frame: at this speed the eye sees the sweep, not the steel.
		var last: Vector3 = n.get("last", at)
		for k in range(1, 6):
			var f := k / 5.0
			var b := lean * Basis(Vector3.UP, spin - dt * 25.0 * (1.0 - f))
			var o := last.lerp(at, f)
			pts.push_front([o - b.z * 0.10 * big, o - b.z * 0.74 * big, float(n["run"])])
			n["run"] = float(n["run"]) + 0.12
		n["last"] = at
		while pts.size() > 52:
			pts.pop_back()
	else:
		for k in 5:
			pts.pop_back()
	var im: ImmediateMesh = n["im"]
	im.clear_surfaces()
	if pts.size() > 2:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in pts.size():
			var e: Array = pts[k]
			for v in 2:
				im.surface_set_color(Color(0.86, 0.90, 1.0, 0.9))
				im.surface_set_uv(Vector2(float(k) / (pts.size() - 1), float(v)))
				im.surface_set_uv2(Vector2(e[2], 0.0))
				im.surface_add_vertex(e[v])
		im.surface_end()
	if p >= 0.985 and _once(rig, "turn"):
		c.fx.burst("metal", at, -way.normalized() + Vector3.UP * 0.4, 1.4)
		c.fx.flash(at, Color("#ffe6c0"), 2.6, 3.5)
		c.sfx("hit_metal_heavy" if inst.get("foe") != null else "swing_heavy", at, -3.0, 1.2)
	_lit(rig, at)

func _give_back() -> void:
	if _thrown != null and is_instance_valid(_thrown):
		_thrown.visible = true
	_thrown = null

func _rend(inst: Dictionary, rig: Dictionary, fr: float, dt: float) -> void:
	var n: Dictionary = rig["n"]
	var from: Vector3 = inst["origin"]
	var goal: Vector3 = inst["target"]
	var way := (goal - from) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else Vector3.FORWARD
	var p := _p(inst, fr)
	var r: MeshInstance3D = n["rend"]
	if fr < 26.0:      # drawn back: the dark gathers along the blade
		n["puff"] = float(n["puff"]) - dt
		if float(n["puff"]) <= 0.0:
			n["puff"] = 0.05
			c.fx.burst("void", c._tip().lerp(c._hilt(), randf() * 0.7), Vector3.UP, 0.35)
		_lit(rig, c._tip())
		return
	if _once(rig, "go"):
		r.visible = true
		c.fx.crack(from + way * 1.0, 1.6, hot())
		c.fx.burst("dust", from + way, way + Vector3.UP * 0.5, 1.2)
		c.sfx("void", from, 1.0, 0.8)
		c.sfx("swing_heavy", from, 0.0, 0.7)
	var at := from.lerp(goal, maxf(0.03, p))
	at.y = g.kit.gy(at.x, at.z) if g.kit != null and from.y > -5.0 and absf(g.kit.gy(at.x, at.z) - from.y) < 3.0 else lerpf(from.y, goal.y, p)
	var fade := 1.0 - clampf((fr - 38.0) / 8.0, 0.0, 1.0)
	var big := lerpf(1.1, 2.1, clampf(p * 1.6, 0.0, 1.0))
	r.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, deg_to_rad(76.0)) * Basis.from_scale(Vector3(big, big, big)), at + Vector3.UP * big * 0.62)
	(n["m"] as ShaderMaterial).set_shader_parameter("alpha", fade)
	n["puff"] = float(n["puff"]) - dt
	if float(n["puff"]) <= 0.0 and fade > 0.3:
		n["puff"] = 0.035
		c.fx.burst("dust", at - way * 0.4, Vector3.UP - way * 0.4, 0.9)
		c.fx.burst("stone", at, Vector3.UP + way * 0.3, 0.6)
		c.fx.burst("shade", at + Vector3.UP * randf_range(0.3, 1.6), -way, 0.55)
	if fade > 0.3:
		_push(n["pts"], at + Vector3.UP * 0.06, 26)
	elif not (n["pts"] as Array).is_empty():
		(n["pts"] as Array).pop_back()
	band(n["im"], n["pts"], 0.13, fade)
	if p >= 0.93 and _once(rig, "end"):
		c.fx.crack(at, 2.2, hot())
		c.fx.burst("void", at + Vector3.UP, -way + Vector3.UP * 0.5, 1.6)
		c.fx.burst("stone", at, Vector3.UP, 1.4)
		c.fx.flash(at + Vector3.UP, hot(), 4.5, 6.0)
		c.sfx("slam", at, -2.0, 0.9)
	_lit(rig, at + Vector3.UP)

func _blades(inst: Dictionary, rig: Dictionary, fr: float) -> void:
	var feet: Vector3 = inst["target"]
	var i := 0
	for b in rig["n"]["blades"]:
		var at := float(b["at"])
		var s: Node3D = b["n"]
		var m: ShaderMaterial = b["m"]
		var show := clampf((fr - i * 2.0) / 14.0, 0.0, 1.0)
		var fall := clampf((fr - (at - 6.0)) / 6.0, 0.0, 1.0)
		if not b["down"]:
			b["spot"] = feet + (b["off"] as Vector3)
		var spot: Vector3 = b["spot"]
		var big := float(b["big"])
		var high := lerpf(float(b["high"]) + 0.5 * pow(1.0 - show, 2.0) + 0.35 * sin(minf(1.0, fr / 34.0) * PI * 0.5), big * 0.30, fall * fall * fall)
		var nose := (Vector3.DOWN - (b["lean"] as Vector3)).normalized()
		s.global_transform = Transform3D(Basis.looking_at(nose, Vector3(cos(b["yaw"]), 0.0, sin(b["yaw"]))) * Basis.from_scale(Vector3(1.8, 1.8, 1.0) * big), spot + Vector3.UP * high - nose * 0.0)
		m.set_shader_parameter("gone", clampf(1.0 - show, 0.0, 1.0) if fr < at else clampf((fr - at - 16.0) / 20.0, 0.0, 1.0))
		if fall >= 1.0 and not b["down"]:
			b["down"] = true
			c.fx.burst("stone", spot, Vector3.UP, 1.1)
			c.fx.burst("dust", spot, Vector3.UP, 1.2)
			c.fx.burst("void", spot + Vector3.UP * 0.4, Vector3.UP, 0.9)
			c.sfx("hit_stone", spot, -3.0, randf_range(0.8, 1.1))
			if i == 6:
				c.fx.crack(spot, 2.6, hot())
				c.fx.flash(spot + Vector3.UP, hot(), 5.0, 7.0)
				c.sfx("slam", spot, 0.0, 0.8)
				g.cam_shake = maxf(g.cam_shake, 0.35)
		i += 1
	_lit(rig, feet + Vector3.UP * 2.0)

func _weight(inst: Dictionary, rig: Dictionary, fr: float, dt: float) -> void:
	var n: Dictionary = rig["n"]
	var feet: Vector3 = inst["target"]
	var ball: MeshInstance3D = n["ball"]
	n["puff"] = float(n["puff"]) - dt
	if fr < 44.0:      # it gathers overhead, and everything loose leans toward it
		var k := clampf(fr / 36.0, 0.0, 1.0)
		var drop := pow(clampf((fr - 37.0) / 7.0, 0.0, 1.0), 2.0)
		var at := feet + Vector3.UP * lerpf(5.6, 0.7, drop)
		ball.global_transform = Transform3D(Basis(Vector3.UP, fr * 0.09) * Basis.from_scale(Vector3(1, lerpf(1.0, 0.6, drop), 1) * lerpf(0.15, 1.15, 1.0 - pow(1.0 - k, 2.0))), at)
		if float(n["puff"]) <= 0.0:
			n["puff"] = 0.05
			var a := randf() * TAU
			var rim := Vector3(cos(a), 0.0, sin(a)) * randf_range(1.6, 3.0)
			c.fx.burst("stone", feet + rim, Vector3.UP * 1.4 - rim * 0.3, 0.45)
			c.fx.burst("shade", at + rim * 0.5 + Vector3.UP * randf_range(-0.6, 0.6), -rim, 0.6)
		_lit(rig, at)
		return
	if _once(rig, "fell"):
		ball.visible = false
		c.fx.shroud(feet, 3.6, 0.9, hot())
		c.fx.crack(feet, 3.0, hot())
		for q in 5:
			var a := TAU * q / 5.0
			var d := Vector3(cos(a), 0.35, sin(a))
			c.fx.burst("dust", feet + d, d, 1.9)
			c.fx.burst("stone", feet + d * 0.7, d + Vector3.UP, 1.3)
		c.fx.burst("void", feet + Vector3.UP, Vector3.UP, 1.8)
		c.fx.flash(feet + Vector3.UP, hot(), 6.0, 8.0)
		c.sfx("slam", feet, 2.0, 0.6)
		g.cam_shake = maxf(g.cam_shake, 0.45)
	_lit(rig, feet + Vector3.UP)

func _hole(inst: Dictionary, rig: Dictionary, fr: float, dt: float) -> void:
	var n: Dictionary = rig["n"]
	var from: Vector3 = n["from"]
	var goal := _goal(inst)
	var ball: MeshInstance3D = n["ball"]
	var p := _p(inst, fr)
	var at := from.lerp(goal, p) + Vector3.UP * sin(p * PI) * 0.7
	var full := clampf(fr / 16.0, 0.0, 1.0) * lerpf(0.26, 0.95, smoothstep(0.75, 1.0, p))
	var end := clampf((fr - 66.0) / 3.0, 0.0, 1.0)
	full *= (1.0 - 0.75 * end) * (1.0 + 0.03 * sin(fr * 0.9))
	if fr < 69.0:
		ball.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * full), at)
		var k := 0
		for im in n["arms"]:      # what light there is goes round it and in
			var pts := []
			var a0 := TAU * k / 5.0 + fr * 0.16
			var tilt := Basis(Vector3(sin(k * 2.1), 0.0, cos(k * 2.1)).normalized(), 0.55)
			for q in 14:
				var f := q / 13.0
				pts.append(at + tilt * Vector3(cos(a0 - f * 2.3), 0.0, sin(a0 - f * 2.3)) * full * lerpf(1.02, 3.2, f))
			band(im, pts, 0.17 * full + 0.02, clampf(fr / 12.0, 0.0, 1.0))
			k += 1
		n["puff"] = float(n["puff"]) - dt
		if float(n["puff"]) <= 0.0 and p > 0.9:
			n["puff"] = 0.06
			var d := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1, 1)).normalized()
			c.fx.burst("shade", at + d * 2.2, -d, 0.6)
	elif _once(rig, "burst"):
		ball.visible = false
		for im in n["arms"]:
			(im as ImmediateMesh).clear_surfaces()
		c.fx.shroud(inst["target"], 3.8, 0.8, hot())
		for q in 4:
			var a := TAU * q / 4.0 + 0.4
			c.fx.burst("shade", at, Vector3(cos(a), 0.4, sin(a)), 1.3)
		c.fx.burst("void", at, Vector3.UP, 2.0)
		c.fx.flash(at, hot(), 6.0, 8.0)
		c.sfx("slam", at, 0.0, 0.8)
		c.sfx("void", at, 2.0, 0.7)
	_lit(rig, at)

## The rig is going. Whatever happened, he has his sword again.
func freed(inst: Dictionary) -> void:
	if String(inst["kind"]) == "boomerang":
		_give_back()

func tick(delta: float) -> void:
	if _thrown != null:
		_thrown_t += delta
		if _thrown_t > 2.0 or c.atk != "" and not String(c.atk).begins_with("cast_"):      # he does not strike with an empty hand
			_give_back()

## The severing wave's own body (kael_combat.spawn_wave moves it).
func wave_node(size: float) -> MeshInstance3D:
	var mi := _node(g.world_root, rend_mesh(), _shader(REND))
	mi.scale = Vector3.ONE * 1.55 * size
	return mi
