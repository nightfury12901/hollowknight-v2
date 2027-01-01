extends Node3D
## A chain of forged links that hangs, drags, pulls tight and breaks. Every joint is a weight on a rope (verlet), the links
## are laid between the joints a quarter turn from each other, and the pitch never changes: there are no gaps to see.
##   var c := IronChain.make(world, 18, 1.0, ground)   ground: Callable(x, z) -> float
##   c.pin_a / c.pin_b = Vector3 or null, then c.step(delta) once a frame.

const PITCH := 0.242          # inside of one link to the inside of the next, at size 1
var p: PackedVector3Array = []
var q: PackedVector3Array = []
var size := 1.0
var pin_a: Variant = null
var pin_b: Variant = null
var ground: Callable
var guide: Callable           # (metres along, whole length) -> Vector3 or null: where a thrown chain wants to be
var guide_w := 0.0
var mm: MultiMesh
var life := -1.0              # broken pieces go after this long
var speed := 0.0              # how fast its far end moved, metres a second
var tight := 0.0              # 1 = pulled straight
var _acc := 0.0

static var _mesh: ArrayMesh
static var _iron: StandardMaterial3D

static func make(parent: Node, links: int, s: float, ground_: Callable) -> Node3D:
	var c: Node3D = load("res://scripts/combat/iron_chain.gd").new()
	c.size = s
	c.ground = ground_
	parent.add_child(c)
	c.global_transform = Transform3D.IDENTITY
	c._links(links)
	return c

func _links(n: int) -> void:
	p.resize(n + 1)
	q.resize(n + 1)
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link()
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = iron()
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 6.0
	add_child(mi)

func length() -> float: return PITCH * size * (p.size() - 1)

## Lay it from a to b with whatever hangs over in the middle.
func lay(a: Vector3, b: Vector3) -> void:
	var over := maxf(0.0, length() - a.distance_to(b))
	for i in p.size():
		var u := i / float(p.size() - 1)
		p[i] = a.lerp(b, u) + Vector3.DOWN * sin(u * PI) * sqrt(over) * 0.55
		q[i] = p[i]
	for i in 40:
		_sub(1.0 / 60.0)
	show_links()

func step(delta: float) -> void:
	if p.is_empty() or delta <= 0.0:
		return
	var was := p[p.size() - 1]
	_acc = minf(_acc + delta, 0.05)
	while _acc > 0.0:
		_sub(minf(_acc, 1.0 / 60.0))
		_acc -= 1.0 / 60.0
	speed = lerpf(speed, was.distance_to(p[p.size() - 1]) / delta, 0.4)
	show_links()
	if life > 0.0:
		life -= delta
		if life < 1.0 and life > 0.0:
			for i in p.size():      # it goes into the snow and the dust, it does not blink out
				p[i].y -= delta * 0.12
		if life <= 0.0:
			queue_free()
			life = -1.0

func kick(v: Vector3, from := 0.0) -> void:
	for i in p.size():
		q[i] -= v * smoothstep(from, 1.0, i / float(p.size() - 1)) / 60.0

func _sub(dt: float) -> void:
	var n := p.size()
	var l := PITCH * size
	for i in n:
		var v := (p[i] - q[i]) * 0.986
		q[i] = p[i]
		p[i] += v.limit_length(1.4) + Vector3.DOWN * 17.0 * dt * dt
	if guide_w > 0.0 and guide.is_valid():
		for i in n:
			var g: Variant = guide.call(i * l, l * (n - 1))
			if g != null:
				p[i] = p[i].lerp(g, guide_w)
	for k in 9:
		if pin_a != null: p[0] = pin_a
		if pin_b != null: p[n - 1] = pin_b
		for i in n - 1:
			var d := p[i + 1] - p[i]
			var m := d.length()
			if m < 0.0001:
				continue
			var e := d * ((m - l) / m)
			var wa := 0.0 if i == 0 and pin_a != null else 0.5
			var wb := 0.0 if i == n - 2 and pin_b != null else 0.5
			var w := wa + wb
			if w > 0.0:
				p[i] += e * (wa / w)
				p[i + 1] -= e * (wb / w)
	if ground.is_valid():
		for i in n:
			var y: float = ground.call(p[i].x, p[i].z) + 0.05 * size
			if p[i].y < y:
				p[i].y = y
				var s := p[i] - q[i]      # it drags on stone
				q[i] = p[i] - Vector3(s.x * 0.62, 0.0, s.z * 0.62)
	tight = smoothstep(0.93, 1.0, p[0].distance_to(p[n - 1]) / length())

## The links between the joints. When both its ends are pinned further apart than it is long the links share the gap.
func show_links() -> void:
	var up := Vector3.UP
	for i in p.size() - 1:
		var d := p[i + 1] - p[i]
		var m := d.length()
		if m < 0.0001:
			continue
		d /= m
		up = up - d * up.dot(d)      # the twist is carried along: no link turns over when the chain goes past upright
		up = up.normalized() if up.length() > 0.05 else d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD).normalized()
		var b := Basis(d.cross(up).normalized(), d, up)
		if i % 2 == 1:
			b = b * Basis(Vector3.UP, PI * 0.5)
		b = b * Basis(Vector3.UP, sin(i * 2.7) * 0.16)      # no two hang quite alike
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(size, size * clampf(m / (PITCH * size), 0.8, 1.35), size)), (p[i] + p[i + 1]) * 0.5))

## Let it out through its ring until it reaches `far` metres with a little over: iron does not stretch.
func pay(far: float) -> void:
	var want := int(ceil(far * 1.03 / (PITCH * size))) + 1
	if want <= p.size():
		return
	var more := PackedVector3Array()
	more.resize(want - p.size())
	more.fill(p[0])
	var was := more.duplicate()
	more.append_array(p)
	was.append_array(q)
	p = more
	q = was
	mm.instance_count = p.size() - 1
	show_links()

## Break at joint k: this one keeps what is before it, the rest comes back as a chain of its own.
func snap(k: int) -> Node3D:
	k = clampi(k, 1, p.size() - 2)
	var rest = make(get_parent(), p.size() - 1 - k, size, ground)
	for i in rest.p.size():
		rest.p[i] = p[k + i]
		rest.q[i] = q[k + i]
	rest.pin_b = pin_b
	pin_b = null
	p.resize(k + 1)
	q.resize(k + 1)
	mm.visible_instance_count = k
	return rest

## One link: a round bar bent into a long loop, flattened a little where the smith closed it.
static func link() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ns := 26
	var nr := 8
	var s := 0.072
	var r := 0.083
	var bar := 0.033
	var rows := []
	for i in ns + 1:
		var a := TAU * i / ns
		var c := Vector3(sin(a) * r, cos(a) * r + (s if cos(a) >= 0.0 else -s), 0)
		var out := Vector3(sin(a), cos(a), 0)
		var weld := exp(-pow((wrapf(a - PI * 0.5, -PI, PI)) / 0.32, 2.0))      # the closed side is thicker
		var row := []
		for j in nr + 1:
			var b := TAU * j / nr
			var o := bar * (1.0 + 0.24 * weld) * (1.0 + 0.05 * sin(i * 2.3 + j * 1.7))
			row.append([c + (out * cos(b) + Vector3.BACK * sin(b) * (1.0 - 0.18 * weld)) * o, Vector2(i / float(ns) * 3.0, j / float(nr))])
		rows.append(row)
	for i in ns:
		for j in nr:
			for v in [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j], rows[i + 1][j + 1], rows[i][j + 1]]:
				st.set_uv(v[1])
				st.set_smooth_group(0)
				st.add_vertex(v[0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	_mesh = st.commit()
	return _mesh

static func iron() -> StandardMaterial3D:
	if _iron != null:
		return _iron
	var m := StandardMaterial3D.new()
	var f := FastNoiseLite.new()
	f.frequency = 0.022
	f.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.36, 0.52, 0.66, 1.0])
	ramp.colors = PackedColorArray([Color("#17161a"), Color("#2f2e33"), Color("#4b4947"), Color("#5a3b28"), Color("#7a4a2c")])      # black, worn, and rust in the hollows
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = f
	t.color_ramp = ramp
	m.albedo_texture = t
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	nt.noise = f
	m.normal_enabled = true
	m.normal_texture = nt
	m.normal_scale = 0.8
	m.metallic = 0.72
	m.roughness = 0.46
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.6
	_iron = m
	return m

## An iron band round a wrist or a neck, with the eye the chain goes through.
static func shackle(rad: float, wide: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var t := rad * 0.17
	var prof := [[-wide, 0.0], [-wide, t], [-wide * 0.7, t * 1.45], [wide * 0.7, t * 1.45], [wide, t], [wide, 0.0]]
	for i in n:
		for j in prof.size() - 1:
			var v := []
			for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(e[0]) / n
				var o: Array = prof[e[1]]
				v.append(Vector3(cos(a) * (rad + o[1]), o[0], sin(a) * (rad + o[1])))
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(v[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = iron()
	for a in 4:
		var rv := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rad * 0.13
		sm.height = rad * 0.2
		sm.radial_segments = 10
		sm.rings = 5
		rv.mesh = sm
		rv.material_override = iron()
		rv.position = Vector3(cos(a * PI * 0.5 + 0.8), 0, sin(a * PI * 0.5 + 0.8)) * (rad + t * 1.4)
		mi.add_child(rv)
	return mi

## What it is made fast to: a block let into the floor, an iron strap over it, and a staple.
static func staple(s := 1.0, stone: Material = null) -> Node3D:
	var h := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(y: float, w: float, cut: float) -> Array:
		return [Vector3(-w + cut, y, -w), Vector3(w - cut, y, -w), Vector3(w, y, -w + cut), Vector3(w, y, w - cut), Vector3(w - cut, y, w), Vector3(-w + cut, y, w), Vector3(-w, y, w - cut), Vector3(-w, y, -w + cut)]
	var rows := [ring.call(-0.4, 0.62, 0.12), ring.call(0.16, 0.60, 0.12), ring.call(0.24, 0.52, 0.12)]
	for r in 2:
		for i in 8:
			var j := (i + 1) % 8
			for v in [rows[r][i], rows[r][j], rows[r + 1][j], rows[r][i], rows[r + 1][j], rows[r + 1][i]]:
				st.add_vertex(v * s)
	for i in range(1, 7):
		for v in [rows[2][0], rows[2][i], rows[2][i + 1]]:
			st.add_vertex(v * s)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = stone
	h.add_child(mi)
	for a in 2:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(1.16, 0.05, 0.16) * s
		bar.mesh = b
		bar.material_override = iron()
		bar.position.y = 0.25 * s
		bar.rotation.y = a * PI * 0.5
		h.add_child(bar)
	var eye := MeshInstance3D.new()
	eye.mesh = link()
	eye.material_override = iron()
	eye.scale = Vector3.ONE * s * 2.0
	eye.position.y = 0.34 * s
	h.add_child(eye)
	return h
