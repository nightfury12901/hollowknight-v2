extends Node3D
## What still stands on the floor of the Astral Crown: five fluted columns that carried its lowest ring. Solid, taller than
## the breath, and the only cover there is; each stops the fire for a moment, then goes to pieces, drum by drum.
## Whatever of the Warden goes through one brings it down. Whole again for the next fight.
##   stops(from, to)        the first standing column between two places, or null
##   heat(col, delta, dir)  fire on it; true when it gives way
##   struck(p, r, dir, k)   something great has been where it stands

const Breakable := preload("res://scripts/combat/breakable.gd")
const AT := [[42.0, 13.2, 6], [112.0, 14.0, 4], [180.0, 13.0, 6], [248.0, 14.0, 5], [318.0, 13.2, 6]]      # degrees from east, metres out, drums
const R := 0.86
const DRUM := 0.94
const HOLDS := 0.85            # seconds of fire
static var _drums := {}
var cols: Array = []           # {"n": breakable, "p": foot, "h": height, "heat": 0..}
var log := {"broken": 0, "saved": 0.0}

func build(art, centre: Vector3) -> void:
	add_to_group("crown_pillars")
	var lime: Material = art.mat("ae_lime")
	var brass: Material = art.mat("ae_metal_plain")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for e in AT:
		var an := deg_to_rad(float(e[0]))
		var b = Breakable.new()
		add_child(b)
		b.position = centre + Vector3(cos(an), 0.0, -sin(an)) * float(e[1]) + Vector3.UP * 0.1
		b.rotation.y = rng.randf() * TAU
		b.floor_y = centre.y + 0.1
		b.set_meta("thins", true)      # one standing before the lens goes to a ghost (clear_view.gd)
		var n: int = e[2]
		_put(b, _box(Vector3(2.35, 0.34, 2.35)), lime, Vector3(0, 0.17, 0), 0.17)
		_put(b, _drum(1.12, 1.02, 0.26, 0), lime, Vector3(0, 0.47, 0), 0.13)
		var y := 0.60
		for i in n:
			_put(b, _drum(R - 0.012 * i, R - 0.012 * (i + 1), DRUM, 1 + (i + n) % 3), lime, Vector3(rng.randf_range(-0.02, 0.02), y + DRUM * 0.5, rng.randf_range(-0.02, 0.02)), 0.42, Vector3(0, rng.randf() * TAU, 0))
			if i in [0, n - 2]:
				_put(b, _drum(R + 0.05, R + 0.05, 0.13, 0), brass, Vector3(0, y + DRUM - 0.10, 0), 0.07)
			y += DRUM
		if n >= 6:      # three of them kept their heads
			_put(b, _drum(0.86, 1.16, 0.42, 0), lime, Vector3(0, y + 0.21, 0), 0.2)
			_put(b, _box(Vector3(2.5, 0.36, 2.5)), lime, Vector3(0, y + 0.60, 0), 0.18, Vector3(0, 0.03, 0))
			y += 0.78
		for i in 12:      # and the core of each drum, which is seen only when it breaks
			var s := rng.randf_range(0.26, 0.5)
			b.piece("stone", Vector3(s, s * 0.8, s * 1.1), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.9, y - 0.7), rng.randf_range(-0.3, 0.3)), Vector3(rng.randf(), rng.randf(), rng.randf()) * 3.0)
		b.solid(Vector3(1.62, y, 1.62), Vector3(0, y * 0.5, 0))
		cols.append({"n": b, "p": Vector3(b.position.x, centre.y + 0.1, b.position.z), "h": y, "heat": 0.0})

func _put(b, mesh: Mesh, m: Material, at: Vector3, half: float, turn := Vector3.ZERO) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.add_to_group("fight_piece")
	b.add_child(n)
	n.transform = Transform3D(Basis.from_euler(turn), at)
	b.bits.append({"n": n, "kind": "stone", "home": n.transform, "half": half, "v": Vector3.ZERO, "spin": Vector3.ZERO, "floor": 0.0, "hits": 0, "wait": 0.0, "down": false})

static func _box(s: Vector3) -> Mesh:
	var m := BoxMesh.new()
	m.size = s
	return m

## One stone of the shaft: sixteen flutes, its rims worn, a bite out of some of them. `kind` 0 is plain (a base, a band).
static func _drum(r0: float, r1: float, h: float, kind: int) -> Mesh:
	var id := "%.2f %.2f %.2f %d" % [r0, r1, h, kind]
	if _drums.has(id):
		return _drums[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + kind
	var bite := rng.randf() * TAU
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64 if kind > 0 else 28
	var rows := [[-0.5, 0.955], [-0.46, 1.0], [0.46, 1.0], [0.5, 0.955]]
	var at := func(i: int, q: Array) -> Vector3:
		var a := TAU * i / n
		var r := lerpf(r0, r1, float(q[0]) + 0.5) * float(q[1])
		if kind > 0:
			r -= 0.055 * pow(absf(sin(a * 8.0)), 0.7)
			var d := absf(wrapf(a - bite, -PI, PI))
			if float(q[0]) > 0.3 and d < 0.5:
				r -= 0.16 * (1.0 - d / 0.5)
		return Vector3(cos(a) * r, float(q[0]) * h, sin(a) * r)
	for i in n:
		for j in 3:
			var p := [at.call(i, rows[j]), at.call(i + 1, rows[j]), at.call(i + 1, rows[j + 1]), at.call(i, rows[j + 1])]
			var uv := [Vector2(float(i) / n, rows[j][0]), Vector2(float(i + 1) / n, rows[j][0]), Vector2(float(i + 1) / n, rows[j + 1][0]), Vector2(float(i) / n, rows[j + 1][0])]
			for q in [0, 1, 2, 0, 2, 3]:
				st.set_smooth_group(j)
				st.set_uv(uv[q] * Vector2(TAU * r0, h))
				st.add_vertex(p[q])
		for e in [[0, -1.0], [3, 1.0]]:
			var c := Vector3(0, float(rows[e[0]][0]) * h, 0)
			var u0: Vector3 = at.call(i, rows[e[0]])
			var u1: Vector3 = at.call(i + 1, rows[e[0]])
			for v in ([c, u0, u1] if float(e[1]) > 0.0 else [c, u1, u0]):
				st.set_smooth_group(-1)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	_drums[id] = m
	return m

func restore() -> void:
	log = {"broken": 0, "saved": 0.0}
	for c in cols:
		c["heat"] = 0.0
		if not c["n"].whole:
			c["n"].restore()

func standing() -> int: return cols.filter(func(c): return c["n"].whole).size()

func _near_line(a: Vector3, b: Vector3, p: Vector3) -> Array:      # [how far off the line, how far along it 0..1], seen from above
	var d := Vector2(b.x - a.x, b.z - a.z)
	var q := Vector2(p.x - a.x, p.z - a.z)
	var k := clampf(q.dot(d) / maxf(d.length_squared(), 0.01), 0.0, 1.0)
	return [q.distance_to(d * k), k]

func stops(a: Vector3, b: Vector3, thick := 0.0):
	var best = null
	var first := 2.0
	for c in cols:
		if not c["n"].whole:
			continue
		var r := _near_line(a, b, c["p"])
		if float(r[0]) < R + 0.12 + thick and float(r[1]) > 0.02 and float(r[1]) < 0.985 and float(r[1]) < first:
			if lerpf(a.y, b.y, float(r[1])) < (c["p"] as Vector3).y + float(c["h"]):
				first = float(r[1])
				best = c
	return best

func heat(c: Dictionary, delta: float, dir: Vector3) -> bool:
	c["heat"] = float(c["heat"]) + delta
	if float(c["heat"]) < HOLDS:
		if randf() < delta * 12.0:
			c["n"].crack((c["p"] as Vector3) + Vector3.UP * randf_range(1.0, 3.2) - dir * R, 0.5, dir)
		return false
	fell(c, (c["p"] as Vector3) + Vector3.UP * 1.8 - dir * 0.6, dir, 1.25)
	return true

func fell(c: Dictionary, p: Vector3, dir: Vector3, k: float) -> void:
	if not c["n"].whole:
		return
	log["broken"] += 1
	var g = c["n"].g
	c["n"].burst(p, dir, k)
	var foot: Vector3 = c["p"]
	for i in 6:
		var d := Vector3(sin(i * TAU / 6.0), 0.0, cos(i * TAU / 6.0))
		g.combat.fx.burst("dust", foot + d + Vector3.UP * randf_range(0.2, 2.6), d + dir + Vector3.UP * 0.3, 2.4)
	g.combat.fx.burst("stone", foot + Vector3.UP * 1.5, dir + Vector3.UP * 0.6, 2.8)
	g.combat.sfx("plate_break", foot, 5.0, 0.55)
	g.combat.sfx("slam", foot, 3.0, 0.6)
	g.get_tree().create_timer(0.45, false).timeout.connect(func(): g.combat.sfx("body_fall", foot, 3.0, 0.6))
	g.cam_shake = maxf(g.cam_shake, 0.5)

## Returns the columns that went.
func struck(p: Vector3, r: float, dir: Vector3, k := 1.0) -> Array:
	var out := []
	for c in cols:
		if c["n"].whole and Vector2(p.x - c["p"].x, p.z - c["p"].z).length() < r + R and p.y < (c["p"] as Vector3).y + float(c["h"]) + r:
			fell(c, Vector3(c["p"].x, clampf(p.y, c["p"].y + 0.5, c["p"].y + float(c["h"])), c["p"].z), dir, k)
			out.append(c)
	return out
