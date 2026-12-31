extends MultiMeshInstance3D
## What is left of the chain that held it: forged links, one end on its hind leg, the other wherever it falls. It has
## weight, it drags, it lies on the floor, and Kael can take hold of the end of it.

const N := 24
const LINK := 0.62
var p := PackedVector3Array()
var was := PackedVector3Array()
var from := Vector3.ZERO           # where it is made fast (world)
var held := Vector3.INF            # and where a hand has the other end
var lead := Vector3.INF            # the loose end is let drift here
var floor_y := 0.0
var lens := Vector3.INF            # nothing of it hangs before this
var rattle := 0.0
var made := false

func make(start: Vector3, mat: Material, link: Mesh, y: float) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	floor_y = y
	from = start
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = link
	multimesh.instance_count = N
	material_override = mat
	extra_cull_margin = 40.0
	add_to_group("fight_piece")
	for i in N + 1:
		p.append(start + Vector3.DOWN * LINK * i * 0.4)
	was = p.duplicate()
	made = true

func end_() -> Vector3: return p[N]

func step(dt: float) -> void:
	if not made:
		return
	dt = clampf(dt, 0.004, 0.025)
	if p[0].distance_to(from) > 14.0:      # it was somewhere else a moment ago
		for i in N + 1:
			p[i] += from - p[0] if i > 0 else Vector3.ZERO
		p[0] = from
		was = p.duplicate()
	for i in range(1, N + 1):
		var v := (p[i] - was[i]) * 0.985
		if p[i].y < floor_y + 0.09:
			v *= Vector3(0.72, 0.0, 0.72)
		was[i] = p[i]
		p[i] += v.limit_length(1.2) + Vector3.DOWN * 16.0 * dt * dt
	if lead != Vector3.INF and held == Vector3.INF:
		p[N] = p[N].lerp(lead, 1.0 - exp(-dt * 5.0))
	for k in 10:
		p[0] = from
		if held != Vector3.INF:
			p[N] = held
		for i in N:
			var d := p[i + 1] - p[i]
			var l := maxf(d.length(), 0.001)
			var fix := d * (1.0 - LINK / l) * 0.5
			if i == 0:
				p[1] -= fix * 2.0
			elif i == N - 1 and held != Vector3.INF:
				p[i] += fix * 2.0
			else:
				p[i] += fix
				p[i + 1] -= fix
		for i in range(1, N + 1):
			if p[i].y < floor_y + 0.08:
				p[i].y = floor_y + 0.08
	if lens != Vector3.INF:
		for i in range(1, N):
			var o := p[i] - lens
			if o.length() < 2.0:
				p[i] = lens + o.normalized() * 2.0
	var fast := 0.0
	for i in N:
		var d := p[i + 1] - p[i]
		var n := d.normalized() if d.length() > 0.001 else Vector3.DOWN
		var x := n.cross(Vector3.FORWARD if absf(n.y) > 0.9 else Vector3.UP).normalized()
		multimesh.set_instance_transform(i, Transform3D(Basis(x, n, x.cross(n)) * Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * LINK / 1.25), (p[i] + p[i + 1]) * 0.5))
		fast = maxf(fast, p[i].distance_to(was[i]) / dt)
	rattle = fast
