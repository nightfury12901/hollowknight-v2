extends Node3D
## What the sea has brought and what it has grown: reef on everything under the tide mark, wrecks, boats, the quays' own litter,
## and what swims past. Nothing here is needed to play.

const F := preload("res://scripts/world/far/found.gd")
const CoralMesh := preload("res://scripts/world/drowned/coral_mesh.gd")
var r
var k
var g
var a
var fish: Array = []             # {"n", "c", "r", "y", "s", "t"}
const DULL := Color(0.62, 0.68, 0.66)

func build() -> void:
	if not F.has("corals"):
		return
	_reef()
	_groves()
	_wrecks()
	_quays()
	_shore()
	_swimmers()

## Every part that stands up as a coral should, with how large it grows and how common it is.
const KINDS := [["corals_05", 1.1, 3], ["corals_04", 1.5, 2], ["corals_03", 1.6, 3], ["corals_01", 1.2, 2], ["corals_10", 1.1, 3], ["corals_08", 0.6, 2], ["corals_07", 0.9, 2], ["corals_06", 1.5, 3],
	["corals_17", 1.2, 2], ["corals_14", 1.2, 3], ["corals_22", 0.9, 2], ["corals_20", 1.6, 3], ["corals_15", 0.7, 2], ["corals_12", 1.2, 1], ["corals_19", 1.2, 1]]

func _reef() -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = 52
	var bag := []
	for i in KINDS.size():
		for j in KINDS[i][2]:
			bag.append(i)
	var lots := {}
	var tubes := {}
	var n := 0
	for i in 16000:
		if n > 1500:
			break
		# half of it about the gardens, the rest wherever the bed comes near the light
		var x := rg.randf_range(-150.0, 160.0)
		var z := rg.randf_range(30.0, 470.0)
		if i % 2 == 0:
			var an := rg.randf() * TAU
			var d := sqrt(rg.randf()) * 46.0
			x = 124.0 + cos(an) * d
			z = 224.0 + sin(an) * d
		var p: Vector3 = r.on(x, z)
		if p.y > 11.2 or p.y < -9.0 or Vector2(x - 124, z - 224).length() < 7.0:
			continue
		if _clear(x, z):
			continue
		var pl: float = r.terrain.masks.get_pixel(clampi(int(x) + 200, 0, 400), clampi(int(z), 0, 520)).r
		if pl > 0.35:
			continue
		var key := Vector2i(int(floor(x / 60.0)), int(floor(z / 60.0)))
		for j in 2 + rg.randi() % 4:      # a head of it, several kinds together
			var o := Vector2(rg.randfn(0.0, 1.0), rg.randfn(0.0, 1.0))
			var e: Array = KINDS[bag[rg.randi() % bag.size()]]
			var s: float = float(e[1]) * rg.randf_range(0.45, 1.25)
			var q: Vector3 = r.on(x + o.x, z + o.y, -0.06 * s)
			if rg.randf() < 0.13:
				if not tubes.has(key):
					tubes[key] = []
				tubes[key].append(F.put(q, rg.randf() * TAU, s * 1.5, rg.randf_range(-0.15, 0.15)))
			else:
				var id := [key, e[0]]
				if not lots.has(id):
					lots[id] = []
				lots[id].append(F.put(q, rg.randf() * TAU, s, rg.randf_range(-0.22, 0.22)))
			n += 1
	for id in lots:
		F.scatter(self, "corals", id[1], lots[id], 95.0, false, DULL)
	for key in tubes:
		F.scatter(self, "tubes", "", tubes[key], 95.0, false, DULL)

## Whole stands of branching coral: great fans across the current, bushes under them. Thick along the swim out to the gardens and in
## them, thinner wherever else the bed comes near the light.
const HUES := [Color(0.50, 0.09, 0.07), Color(0.52, 0.20, 0.26), Color(0.50, 0.32, 0.12), Color(0.27, 0.14, 0.30), Color(0.34, 0.37, 0.31)]
func _groves() -> void:
	if OS.get_cmdline_user_args().has("--old-far-look"):
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = 2024
	var lots := {}
	var made := 0
	for i in 1200:
		if made >= 120:
			break
		var x := rg.randf_range(-150.0, 160.0)
		var z := rg.randf_range(40.0, 460.0)
		if i % 3 == 0:
			x = rg.randf_range(40.0, 98.0)
			z = rg.randf_range(196.0, 256.0)
		elif i % 3 == 1:
			var an := rg.randf() * TAU
			var d := sqrt(rg.randf()) * 44.0
			x = 124.0 + cos(an) * d
			z = 224.0 + sin(an) * d
		var p: Vector3 = r.on(x, z)
		if p.y > 8.6 or p.y < -9.0 or Vector2(x - 124, z - 224).length() < 8.0 or _clear(x, z):
			continue
		if r.terrain.masks.get_pixel(clampi(int(x) + 200, 0, 400), clampi(int(z), 0, 520)).r > 0.35:
			continue
		var key := Vector2i(int(floor(x / 50.0)), int(floor(z / 50.0)))
		var hue: int = rg.randi() % HUES.size()
		var room := clampf((11.4 - p.y) * 0.55, 0.9, 4.6)      # it stops short of the air
		var face := rg.randf() * TAU
		for j in 2 + rg.randi() % 3:
			_grow(lots, key, "fan", j, HUES[hue if j < 3 else (hue + 1) % 5], x + rg.randfn(0.0, 1.5), z + rg.randfn(0.0, 1.5), face + rg.randf_range(-0.5, 0.5), minf(rg.randf_range(1.6, 4.4), room), rg)
		for j in 4 + rg.randi() % 4:
			_grow(lots, key, "bush", j, HUES[(hue + j % 2 * 2) % 5], x + rg.randfn(0.0, 2.1), z + rg.randfn(0.0, 2.1), rg.randf() * TAU, minf(rg.randf_range(0.5, 1.7), room), rg)
		made += 1
	for id in lots:
		CoralMesh.scatter(self, id[1], id[2], lots[id], id[3], 78.0)

func _grow(lots: Dictionary, key: Vector2i, shape: String, j: int, c: Color, x: float, z: float, yaw: float, s: float, rg: RandomNumberGenerator) -> void:
	if _clear(x, z):
		return
	var id := [key, shape, j % 3, c]
	if not lots.has(id):
		lots[id] = []
	lots[id].append(F.put(r.on(x, z, -0.05), yaw, s, rg.randf_range(-0.16, 0.16)))

## Where Kael swims, climbs or turns something.
func _clear(x: float, z: float) -> bool:
	for c in [[98, 214, 4.5], [146, 204, 9.0], [128, 254, 9.5]]:
		if Vector2(x - c[0], z - c[1]).length() < c[2]:
			return true
	return absf(x) < 5.0 and z < 330.0

func _wrecks() -> void:
	# a ship on her side off the gate, and another beyond the last beach that nobody has been out to
	F.prop(self, "pinnace", r.at(41.0, 5.4, 84.0), 205.0, {"tilt": Vector3(-5, 0, 19), "vis": 700.0, "tint": Color(0.72, 0.78, 0.76)})
	F.prop(self, "pinnace", r.at(34.0, 7.6, 556.0), 62.0, {"tilt": Vector3(7, 0, -24), "vis": 900.0, "shadow": false, "tint": Color(0.72, 0.78, 0.76)})
	for e in [[-14, 74, 9.0, 30, 14], [24, 98, 8.0, 100, -20], [-31.5, 128, 6.6, 175, 12], [36.5, 172, 6.6, 10, -15], [88, 190, 6.0, 60, 24]]:      # rowing boats, sunk
		var p: Vector3 = r.on(e[0], e[1])
		F.prop(self, "rowboat", Vector3(p.x, minf(p.y + 0.1, e[2]), p.z), e[3], {"tilt": Vector3(4, 0, e[4]), "tint": Color(0.6, 0.72, 0.66)})

func _quays() -> void:
	var y := 11.7
	# Saltmarket still works for a living
	for e in [["ik_barrel", -47.6, 121.4], ["ik_barrel", -48.4, 122.2], ["ik_crate", -47.8, 132.4], ["ik_sacks", -48.8, 131.4], ["ik_crate", -47.2, 170.6], ["ik_barrel", -48.2, 171.4], ["ik_barrel", -47.0, 172.2],
			["ik_crate", 47.4, 118.0], ["ik_sacks", 48.2, 119.0], ["ik_barrel", 47.4, 176.6], ["ik_crate", -13.0, 145.0], ["ik_barrel", 13.0, 158.8], ["ik_barrel", 12.4, 145.2], ["ik_crate", 13.4, 190.6], ["ik_barrel", -13.2, 190.0]]:
		k.InteriorArt.prop(k, self, e[0], r.at(e[1], y, e[2]), e[2] * 31.0, 0.95, "sanctuary")
	# nets and rope: what a harbour is made of
	for e in [[-41.6, 136, 0.5], [-41.4, 169, 0.6], [41.6, 126, 0.5], [41.4, 186, 0.6], [-26.6, 126, 0.45], [26.6, 170, 0.45]]:
		for i in 4:
			var t := TorusMesh.new()
			t.inner_radius = e[2] * (0.62 - 0.05 * i)
			t.outer_radius = t.inner_radius + 0.09
			t.rings = 22
			t.ring_segments = 6
			var mi := MeshInstance3D.new()
			mi.mesh = t
			mi.material_override = a.m("wood")
			mi.position = r.at(e[0] + 0.03 * i, y + 0.05 + 0.08 * i, e[1])
			mi.visibility_range_end = 60.0
			add_child(mi)
	F.prop(self, "helmet", r.at(-47.9, y + 0.98, 132.5), 60.0, {"vis": 50.0})
	# one who came to bring something up, and stayed: stone now
	F.prop(self, "diver", r.on(-60.0, 100.0, -0.3), 20.0, {"s": 1.05, "tilt": Vector3(6, 0, 8), "tint": Color(0.34, 0.42, 0.40), "vis": 70.0})
	F.prop(self, "diver", r.on(104.0, 246.0, -0.35), 200.0, {"s": 1.05, "tilt": Vector3(-7, 0, 5), "tint": Color(0.34, 0.42, 0.40), "vis": 70.0})

func _shore() -> void:
	for e in [[-24, 476, 20, 1.0], [24, 488, 100, 1.1], [-20, 500, 200, 0.9], [22, 505, 310, 1.0], [-6, 507, 80, 0.7], [-33, 488, 150, 1.2], [34, 498, 40, 1.2]]:
		F.prop(self, "shore", r.on(e[0], e[1], -0.35), e[2], {"s": e[3], "vis": 260.0, "tint": Color(0.86, 0.88, 0.88)})
	F.prop(self, "helmet", r.on(9.4, 489.5, -0.12), 300.0, {"tilt": Vector3(24, 0, 60), "vis": 50.0})
	F.prop(self, "rowboat", r.on(19, 500, -0.25), 200.0, {"tilt": Vector3(0, 0, -24), "box": Vector3(1.6, 0.8, 4.2)})
	var rg := RandomNumberGenerator.new()
	rg.seed = 9
	var bones := []
	for i in 90:
		var x := rg.randf_range(-34.0, 34.0)
		var z := rg.randf_range(470.0, 512.0)
		if Vector2(x - 4, z - 484).length() < 4.0:
			continue
		bones.append(F.put(r.on(x, z, -0.03), rg.randf() * TAU, rg.randf_range(0.10, 0.42), rg.randf_range(-0.8, 0.8)))
	if OS.get_cmdline_user_args().has("--old-far-look"):
		for i in 3:
			F.scatter(self, "corals", ["corals_10", "corals_06", "corals_03"][i], bones.slice(i * 30, i * 30 + 30), 60.0, true, Color(0.75, 0.75, 0.72))
		return
	# out of the water it is only what it stood on: white, broken, half in the sand
	for i in 3:
		CoralMesh.scatter(self, "bush", i, bones.slice(i * 22, i * 22 + 22), Color(0.62, 0.60, 0.53), 60.0)
	# where the tide turned: a line of weed and small stuff, and the rock coming up through the sand behind it
	for e in [[-29, 474, 0.55, 40], [30, 473, 0.6, 200], [-37, 502, 1.0, 90], [38, 509, 0.9, 300], [-15, 511, 0.6, 10], [16, 512, 0.7, 170]]:
		F.prop(self, "shore", r.on(e[0], e[1], -0.4), e[3], {"s": e[2], "vis": 260.0, "tint": Color(0.80, 0.84, 0.84)})
	F.prop(self, "rowboat", r.on(-22.0, 505.0, -0.45), 330.0, {"tilt": Vector3(-7, 0, 28), "box": Vector3(1.6, 0.8, 4.2), "tint": Color(0.62, 0.66, 0.62)})

func _swimmers() -> void:
	for e in [["shark", 124, 224, 33.0, 5.0, 2.4, 0.10], ["shark", 124, 224, 26.0, 7.4, 1.8, -0.13], ["shark", 0, 432, 52.0, 6.0, 3.0, 0.08], ["angler", -20, 262, 24.0, -1.0, 0.42, 0.07], ["angler", 118, 226, 39.0, 1.6, 0.30, -0.06]]:
		var h: Node3D = a.holder(self)
		var n: Node3D = F.prop(h, e[0], Vector3.ZERO, 0.0 if e[0] == "shark" else 180.0, {"s": e[5], "vis": 120.0, "shadow": false, "tint": Color(0.7, 0.8, 0.8)})
		if n == null:
			continue
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			var p := ap[0] as AnimationPlayer
			var id: String = "Swim" if p.has_animation("Swim") else p.get_animation_list()[0]
			p.get_animation(id).loop_mode = Animation.LOOP_LINEAR
			p.play(id, -1, 0.8)
		if e[0] == "angler":
			a.light(h, Vector3(0, 0.7, -2.0), Color("#8ff0dc"), 0.8, 6.0, 70.0)
		fish.append({"n": h, "c": Vector2(e[1], e[2]), "r": e[3], "y": e[4], "s": e[6], "t": fish.size() * 1.9})

func tick(delta: float) -> void:
	var top: float = r.water.level("sea") - 1.4
	for f in fish:
		f["t"] = float(f["t"]) + delta * float(f["s"])
		var t: float = f["t"]
		var rad: float = float(f["r"]) * (1.0 + 0.14 * sin(t * 2.3))
		var p: Vector3 = r.at(f["c"].x + cos(t) * rad, minf(float(f["y"]) + 0.9 * sin(t * 1.7), top), f["c"].y + sin(t) * rad)
		var n: Node3D = f["n"]
		n.visible = r.terrain.height_at(p.x, p.z) < p.y - 0.5
		var d := p - n.position
		n.position = p
		if d.length() > 0.0001 and d.length() < 5.0:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 4.0))
