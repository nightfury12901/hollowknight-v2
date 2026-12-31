extends Node3D
## Vareth terrain: an authored height function sampled onto a 1 m grid.
## Geography (see VARETH_IMPLEMENTATION.md): the Root-Cut Gorge's lower falls run west out of the
## Sanctuary mountain into the Verdant Approach; the Warden Ridge (x ~ -264) separates the Approach
## from Hearthward's basin and is pierced only by the Rootbound Gate notch; the River of Returning
## crosses the west; the Heartwood Basin is a sinkhole in the western hills.
## Render mesh: 2 m grid with vertex-colour masks (R road, G wet margin, B corruption).
## Collision: HeightMapShape3D at 1 m. Water bodies are ribbons along the river/stream lines.

const X0 := -472.0
const X1 := -128.0
const Z0 := -202.0
const Z1 := 202.0
const NX := 345            # 1 m samples along x (X0..X1)
const NZ := 405            # 1 m samples along z (Z0..Z1)

## Gorge floor line: from the Ancient Way far door down to the gorge mouth.
const GORGE := [Vector2(-150, -12), Vector2(-163, -14), Vector2(-178, -9), Vector2(-196, -4)]
const GORGE_Y0 := 3.6
const GATE_TUNNEL_Z := -12.0
const GORGE_Y1 := 0.8
## River of Returning, west to east; it passes under the Warden Ridge through the old culvert.
const RIVER := [Vector2(-476, 150), Vector2(-430, 141), Vector2(-392, 130), Vector2(-352, 126), Vector2(-320, 119),
	Vector2(-290, 122), Vector2(-266, 120), Vector2(-240, 126), Vector2(-216, 140), Vector2(-203, 168), Vector2(-198, 206)]
const RIVER_BED := -4.0
const RIVER_SURFACE := -1.3
## The gorge falls' stream: drops from the north wall, crosses the Approach and joins the river.
const STREAM := [Vector2(-172, -23.5), Vector2(-176, -15), Vector2(-196, 4), Vector2(-212, 34), Vector2(-221, 78), Vector2(-226, 124)]
## The old civic road (paving mask): gorge -> gate -> Hearthward, branches to the aqueduct, grove, sanctum.
const ROADS := [
	[Vector2(-150, -12), Vector2(-178, -9), Vector2(-200, -4), Vector2(-232, -7), Vector2(-262, -5), Vector2(-292, 0), Vector2(-318, 8)],
	[Vector2(-318, 8), Vector2(-338, 30), Vector2(-350, 44)],
	[Vector2(-318, 8), Vector2(-352, -30), Vector2(-388, -78), Vector2(-414, -112)],
	[Vector2(-330, 14), Vector2(-368, 24), Vector2(-398, 30)],
]
const RIDGE_X := -264.0
const GATE_Z := -5.0
const HEARTH_C := Vector2(-320, 10)
const HEARTH_Y := 6.0
const GROVE_C := Vector2(-415, -120)
const BASIN_C := Vector2(-440, -40)
const BASIN_FLOOR := -24.0
## Openings through the sheet (x0, z0, x1, z1; even metres): a height field cannot leave a doorway in a
## cliff by itself, and without these the hill ran straight across the Sanctum's front door and the
## passage from the Heartwood into the basin. Each is faced with masonry by its location.
const OPENINGS := [Rect2i(-444, 26, 4, 8), Rect2i(-414, -38, 4, 6),
	Rect2i(-250, -44, 6, 4), Rect2i(-296, -18, 6, 4)]      # the sinkhole and root-lift shafts
const SANCTUM_CUT := [Vector2(-392, 30), Vector2(-420, 30)]
## Corrupted ground centres (x, z, radius): the basin, the gate roots, the first corrupted growth.
const CORRUPT := [Vector3(-440, -48, 28), Vector3(-262, -5, 14), Vector3(-214, -24, 9), Vector3(-410, 30, 14), Vector3(-300, 120, 8)]

var noise := FastNoiseLite.new()
var heights := PackedFloat32Array()
var built := false
var mesh_instance: MeshInstance3D
var ground_material: ShaderMaterial
var water_nodes: Array = []

func _init() -> void:
	noise.seed = 2611
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_sample()

# --- Height function --------------------------------------------------------------------------
static func seg(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return Vector2(p.distance_to(a + ab * t), t)

## Distance to a polyline and the normalised position along it.
static func poly(p: Vector2, pts: Array) -> Vector2:
	var best := INF
	var along := 0.0
	var total := 0.0
	var lens: Array = []
	for i in range(pts.size() - 1):
		var l: float = (pts[i + 1] as Vector2).distance_to(pts[i])
		lens.append(l)
		total += l
	var acc := 0.0
	for i in range(pts.size() - 1):
		var r := seg(p, pts[i], pts[i + 1])
		if r.x < best:
			best = r.x
			along = (acc + r.y * lens[i]) / total
		acc += lens[i]
	return Vector2(best, along)

static func sstep(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

func _h(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var n := noise.get_noise_2d(x, z)
	var h := 3.4 + n * 2.6
	# The west basin sits a little higher; the western hills rise toward the rim.
	h += sstep(-262.0, -300.0, x) * 1.8
	h += sstep(-395.0, -450.0, x) * 16.0 * (1.0 - sstep(120.0, 150.0, z))
	# Outer rim: everything rises into cliffs near the region edge.
	var db := minf(minf(x - X0, z - Z0), Z1 - z)
	if db < 34.0:
		h += pow(1.0 - db / 34.0, 2.0) * 46.0
	# The Sanctuary mountain the Ancient Way runs through, and the gorge highland west of it.
	var hi := sstep(-206.0, -188.0, x)
	h = lerpf(h, 23.0 + n * 3.0, hi)
	h = lerpf(h, 44.0 + n * 4.0, sstep(-160.0, -146.0, x))
	# Root-Cut Gorge: a floor that descends west, walls that steepen to the highland.
	if x > -215.0:
		var g := poly(p, GORGE)
		var floor_y := lerpf(GORGE_Y0, GORGE_Y1, g.y)
		var wall := floor_y + pow(clampf((g.x - 6.5) / 17.0, 0.0, 1.0), 1.4) * 30.0 + n * 1.2 * sstep(6.0, 12.0, g.x)
		if x < -190.0:
			wall = lerpf(wall, h, sstep(-190.0, -205.0, x))
		h = minf(h, wall)
	# Warden Ridge: crest 15 m (26 m north of z -60), pierced by the gate notch at z -5.
	var dr := absf(x - RIDGE_X)
	if dr < 16.0:
		var crest := lerpf(15.0, 27.0, sstep(-50.0, -80.0, z)) + n * 2.0
		var ridge := crest * (1.0 - pow(clampf((dr - 2.5) / 13.5, 0.0, 1.0), 1.6))
		var notch := sstep(9.0, 5.0, absf(z - GATE_Z))
		ridge = lerpf(ridge, 2.2, notch)
		h = maxf(h, ridge)
	# Hearthward terrace.
	var dh := Vector2((x - HEARTH_C.x) / 1.15, z - HEARTH_C.y).length()
	h = lerpf(h, HEARTH_Y + n * 0.3, 1.0 - sstep(30.0, 42.0, dh))
	# Forgotten Grove clearing.
	h = lerpf(h, 5.0 + n * 0.4, 1.0 - sstep(16.0, 26.0, p.distance_to(GROVE_C)))
	# Stream bed.
	if x < -165.0 and z > -32.0 and z < 130.0:
		var s := poly(p, STREAM)
		if s.x < 4.0:
			h -= 1.3 * pow(1.0 - s.x / 4.0, 1.5)
	# River of Returning: bed, inner bank, first terrace, second terrace.
	if z > 95.0:
		var rv := poly(p, RIVER)
		if rv.x < 40.0:
			var prof: float
			if rv.x < 6.5:
				prof = RIVER_BED
			elif rv.x < 11.0:
				prof = lerpf(RIVER_BED, 0.2, sstep(6.5, 11.0, rv.x))
			elif rv.x < 22.0:
				prof = 0.2 + (rv.x - 11.0) * 0.05
			else:
				prof = lerpf(0.75, 3.4, sstep(22.0, 30.0, rv.x))
			h = minf(h, prof) if rv.x < 30.0 else lerpf(minf(h, prof), h, sstep(30.0, 40.0, rv.x))
	# Sanctum approach cut: a ravine descending west into the hills.
	var sc := seg(p, SANCTUM_CUT[0], SANCTUM_CUT[1])
	if sc.x < 16.0:
		var cut_y := lerpf(5.0, -4.0, sc.y)
		var cut := cut_y + pow(clampf((sc.x - 4.5) / 9.0, 0.0, 1.0), 1.3) * 22.0
		h = minf(h, cut)
	# Heartwood Basin: a sinkhole with a flat floor.
	var dbn := p.distance_to(BASIN_C)
	if dbn < 44.0:
		var bowl := BASIN_FLOOR + pow(clampf((dbn - 24.0) / 16.0, 0.0, 1.0), 0.8) * 46.0
		h = minf(h, bowl)
	elif dbn < 64.0:
		h = minf(h, BASIN_FLOOR + 46.0 + (dbn - 44.0) * 2.0)   # the western rim used to drop sheer here
	# The Ancient Way tunnel runs under the mountain to the far door at x -150: no ground inside it
	# (its own floor, walls and roof are Sanctuary geometry).
	if x > -150.0 and absf(z - GATE_TUNNEL_Z) < 5.0:
		h = minf(h, GORGE_Y0 - 3.0)
	return h

func _sample() -> void:
	heights.resize(NX * NZ)
	for iz in range(NZ):
		var z := Z0 + float(iz)
		for ix in range(NX):
			heights[iz * NX + ix] = _h(X0 + float(ix), z)
	built = true

func contains(x: float, z: float) -> bool:
	return x >= X0 and x <= X1 and z >= Z0 and z <= Z1

func height_at(x: float, z: float) -> float:
	var fx := clampf(x - X0, 0.0, float(NX - 1))
	var fz := clampf(z - Z0, 0.0, float(NZ - 1))
	var x0 := mini(int(fx), NX - 2)
	var z0 := mini(int(fz), NZ - 2)
	var tx := fx - float(x0)
	var tz := fz - float(z0)
	var h00 := heights[z0 * NX + x0]
	var h10 := heights[z0 * NX + x0 + 1]
	var h01 := heights[(z0 + 1) * NX + x0]
	var h11 := heights[(z0 + 1) * NX + x0 + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

func footprint_range(center: Vector3, half_x: float, half_z: float, yaw: float = 0.0) -> Vector2:
	var lo := INF
	var hi := -INF
	var basis := Basis(Vector3.UP, yaw)
	for ix in range(-2, 3):
		for iz in range(-2, 3):
			var q := center + basis * Vector3(half_x * float(ix) / 2.0, 0.0, half_z * float(iz) / 2.0)
			var hh := height_at(q.x, q.z)
			lo = minf(lo, hh)
			hi = maxf(hi, hh)
	return Vector2(lo, hi)

## Overwrites the terrain under a footprint (used before building: levelled plazas, cut tunnels).
func flatten(center: Vector2, radius: float, y: float, feather: float = 4.0) -> void:
	for iz in range(maxi(0, int(center.y - radius - feather - Z0)), mini(NZ, int(center.y + radius + feather - Z0) + 2)):
		for ix in range(maxi(0, int(center.x - radius - feather - X0)), mini(NX, int(center.x + radius + feather - X0) + 2)):
			var d := Vector2(X0 + ix, Z0 + iz).distance_to(center)
			var w := 1.0 - sstep(radius, radius + feather, d)
			var i := iz * NX + ix
			heights[i] = lerpf(heights[i], y, w)

# --- Build -----------------------------------------------------------------------------------
func _masks(x: float, z: float) -> Color:
	var p := Vector2(x, z)
	var road := 0.0
	for r in ROADS:
		var d := poly(p, r).x
		road = maxf(road, 1.0 - sstep(1.6, 3.2, d))
	var wet := 0.0
	if z > 95.0:
		var rv := poly(p, RIVER).x
		wet = maxf(wet, 1.0 - sstep(9.0, 14.0, rv))
	if z > -35.0 and z < 132.0 and x < -165.0:
		wet = maxf(wet, 1.0 - sstep(2.2, 4.5, poly(p, STREAM).x))
	var cor := 0.0
	for c in CORRUPT:
		var cc: Vector3 = c
		cor = maxf(cor, 1.0 - sstep(cc.z * 0.55, cc.z, p.distance_to(Vector2(cc.x, cc.y))))
	return Color(road, wet, cor, 1.0)

func build(material: ShaderMaterial) -> void:
	ground_material = material
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 2
	var cols := (NX - 1) / step + 1
	var rows := (NZ - 1) / step + 1
	for jz in range(rows):
		for jx in range(cols):
			var ix := mini(jx * step, NX - 1)
			var iz := mini(jz * step, NZ - 1)
			var x := X0 + ix
			var z := Z0 + iz
			var y := heights[iz * NX + ix]
			var hl := heights[iz * NX + maxi(ix - 1, 0)]
			var hr := heights[iz * NX + mini(ix + 1, NX - 1)]
			var hd := heights[maxi(iz - 1, 0) * NX + ix]
			var hu := heights[mini(iz + 1, NZ - 1) * NX + ix]
			st.set_normal(Vector3(hl - hr, 2.0, hd - hu).normalized())
			st.set_color(_masks(x, z))
			st.set_uv(Vector2(x, z) * 0.1)
			st.add_vertex(Vector3(x, y, z))
	for jz in range(rows - 1):
		for jx in range(cols - 1):
			var cell := Vector2i(int(X0) + jx * step, int(Z0) + jz * step)
			if OPENINGS.any(func(o: Rect2i) -> bool: return o.has_point(cell)):
				continue
			var a := jz * cols + jx
			var b := a + 1
			var c := a + cols
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	var mesh := st.commit()
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "VarethTerrain"
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	add_child(mesh_instance)
	# Collision: height maps at 1 m spacing, in panels around the openings (edges shared).
	var body := StaticBody3D.new()
	body.name = "VarethTerrainCollision"
	var panels: Array[Rect2i] = [Rect2i(0, 0, NX - 1, NZ - 1)]
	for o: Rect2i in OPENINGS:
		var h := Rect2i(o.position - Vector2i(int(X0), int(Z0)), o.size)
		var next: Array[Rect2i] = []
		for p in panels:
			if not p.intersects(h):
				next.append(p)
				continue
			for q: Rect2i in [Rect2i(p.position, Vector2i(p.size.x, h.position.y - p.position.y)),
					Rect2i(p.position.x, h.end.y, p.size.x, p.end.y - h.end.y),
					Rect2i(p.position.x, h.position.y, h.position.x - p.position.x, h.size.y),
					Rect2i(h.end.x, h.position.y, p.end.x - h.end.x, h.size.y)]:
				if q.has_area():
					next.append(q)
		panels = next
	for p in panels:
		_collision_panel(body, p.position.x, p.position.y, p.end.x, p.end.y)
	for q in ([] if OS.get_cmdline_user_args().has("--bare-seams") else preload("res://scripts/world/ground_seams.gd").strips(panels, _holes(), Rect2i(0, 0, NX - 1, NZ - 1))):
		_collision_panel(body, q.position.x, q.position.y, q.end.x, q.end.y)
	add_child(body)

func _holes() -> Array:
	return OPENINGS.map(func(o: Rect2i) -> Rect2i: return Rect2i(o.position - Vector2i(int(X0), int(Z0)), o.size))

func _collision_panel(body: StaticBody3D, ix0: int, iz0: int, ix1: int, iz1: int) -> void:
	var w := ix1 - ix0 + 1
	var d := iz1 - iz0 + 1
	var data := PackedFloat32Array()
	for iz in range(iz0, iz1 + 1):
		data.append_array(heights.slice(iz * NX + ix0, iz * NX + ix1 + 1))
	var shape := HeightMapShape3D.new()
	shape.map_width = w
	shape.map_depth = d
	shape.map_data = data
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(X0 + (ix0 + ix1) * 0.5, 0.0, Z0 + (iz0 + iz1) * 0.5)
	body.add_child(cs)

## A water ribbon following a line. `surface` is a constant height or, if NAN, follows the bed + depth.
func water_ribbon(pts: Array, width: float, surface: float, mat: Material, bed_depth: float = 0.55) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var samples: Array = []
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(2, int(a.distance_to(b) / 2.0))
		for k in range(n):
			samples.append(a.lerp(b, float(k) / float(n)))
	samples.append(pts[pts.size() - 1])
	var idx := 0
	for i in range(samples.size()):
		var c: Vector2 = samples[i]
		var nxt: Vector2 = samples[mini(i + 1, samples.size() - 1)]
		var prv: Vector2 = samples[maxi(i - 1, 0)]
		var dir := (nxt - prv).normalized()
		var side := Vector2(-dir.y, dir.x) * width * 0.5
		var y := surface
		if is_nan(surface):
			y = height_at(c.x, c.y) + bed_depth
		# Streams follow the ground: an edge never hangs above a bank that falls away under it.
		var ya := y
		var yb := y
		if is_nan(surface):
			ya = minf(y, height_at(c.x + side.x, c.y + side.y) + 0.25)
			yb = minf(y, height_at(c.x - side.x, c.y - side.y) + 0.25)
		st.set_uv(Vector2(0, i)); st.add_vertex(Vector3(c.x + side.x, ya, c.y + side.y))
		st.set_uv(Vector2(1, i)); st.add_vertex(Vector3(c.x - side.x, yb, c.y - side.y))
		if i > 0:
			st.add_index(idx - 2); st.add_index(idx - 1); st.add_index(idx)
			st.add_index(idx - 1); st.add_index(idx + 1); st.add_index(idx)
		idx += 2
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	water_nodes.append(mi)
	return mi
