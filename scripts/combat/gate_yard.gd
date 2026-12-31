extends Node3D
## The Gate-Breaker's yard: the barred gate he comes through, and three stubs of the old wall that he, or his head, can bring
## down. Built once with the region; it is put back whole when the fight is begun again, and stays down once he is dead.

const Breakable := preload("res://scripts/combat/breakable.gd")
const GATE := Vector3(-54.5, 0.0, -2.0)          # it looks east, at Kael
const STUBS := [[Vector3(-46.5, 0, 9.5), 0.12, 3.8, 2.9], [Vector3(-46.0, 0, -12.5), -0.10, 3.9, 3.0], [Vector3(-39.0, 0, 7.0), 1.15, 3.2, 2.7]]
var g
var gate                       # breakable.gd
var stubs: Array = []

static func build(game):
	var y = (load("res://scripts/combat/gate_yard.gd") as GDScript).new()
	y.name = "GateYard"
	y.g = game
	game.world_root.add_child(y)
	y._make()
	return y

func _new(at: Vector3, yaw: float):
	var b = Breakable.new()
	b.g = g
	add_child(b)
	b.global_position = Vector3(at.x, g.kit.gy(at.x, at.z), at.z)
	b.rotation.y = yaw
	return b

func _make() -> void:
	gate = _new(GATE, PI * 0.5)      # its x runs along the wall, its z is the way out of it (east)
	for s in [-1.0, 1.0]:
		var rows := 9
		for r in rows:      # two piers
			for q in 2:
				var long: bool = (r + q) % 2 == 0
				gate.piece("stone" if (r * 3 + q) % 4 else "dark", Vector3(0.92 if long else 0.66, 0.56, 1.3), Vector3(s * (2.45 + (0.42 if q == 0 else 1.22)), (r + 0.5) * 0.57 - 0.12, 0.0))
		gate.wall(3.4, 3.4, 0.95, 5 if s < 0 else 11, s * 5.9)
		gate.solid(Vector3(1.8, 5.2, 1.3), Vector3(s * 3.3, 2.5, 0.0), true)
		gate.solid(Vector3(3.4, 2.4, 0.95), Vector3(s * 5.9, 1.2, 0.0), true)
		for p in 5:      # one leaf, five planks, three bands
			gate.piece("wood", Vector3(0.45, 4.25, 0.13), Vector3(s * (0.27 + p * 0.47), 2.1, -0.1))
		for q in 3:
			gate.piece("iron", Vector3(1.15, 0.2, 0.07), Vector3(s * 0.62, 0.7 + q * 1.35, 0.0))
			gate.piece("iron", Vector3(1.15, 0.2, 0.07), Vector3(s * 1.80, 0.7 + q * 1.35, 0.0))
	gate.piece("wood", Vector3(4.7, 0.34, 0.26), Vector3(0, 1.95, 0.14))      # the bar across it
	for i in 5:
		gate.piece("stone" if i % 2 else "dark", Vector3(1.34, 0.7, 1.35), Vector3((i - 2) * 1.36, 4.72, 0.0))
	for i in 3:
		gate.piece("stone", Vector3(1.3, 0.55, 1.1), Vector3((i - 1) * 1.5, 5.32, 0.0), Vector3(0, 0.05 * (i - 1), 0))
	gate.solid(Vector3(4.9, 5.0, 0.4), Vector3(0, 2.5, 0.0))
	for i in STUBS.size():
		var s: Array = STUBS[i]
		var b = _new(s[0], s[1])
		b.wall(s[2], s[3], 0.95, 21 + i * 4)
		b.solid(Vector3(s[2], float(s[3]) * 0.85, 0.95), Vector3(0, float(s[3]) * 0.42, 0))
		b.see_through()
		stubs.append(b)

func restore() -> void:
	gate.restore()
	for s in stubs:
		s.restore()

## The standing stub nearest to a place, and where on its face a body run at it would strike.
## {"n", "at" (on its face, at its foot), "dir" (into it)} or {}.
func near(p: Vector3, reach: float) -> Dictionary:
	var best := {}
	var most := reach
	for s in stubs:
		if not s.whole:
			continue
		var l: Vector3 = s.global_transform.affine_inverse() * p
		var side := 1.0 if l.z >= 0.0 else -1.0
		var on := Vector3(clampf(l.x, -0.7, 0.7), 0.0, side * 0.5)
		var w: Vector3 = s.global_transform * on
		var d := Vector2(w.x - p.x, w.z - p.z).length()
		if d < most and absf(l.z) > 1.6:
			most = d
			best = {"n": s, "at": w, "dir": (s.global_basis * Vector3(0, 0, -side)).normalized()}
	return best

## Something great has met a stub of it at speed.
func struck(p: Vector3, dir: Vector3) -> bool:
	for s in stubs:
		if s.whole and (s.global_transform.affine_inverse() * p).length() < 2.9:
			s.burst(p, dir, 1.0)
			return true
	return false
