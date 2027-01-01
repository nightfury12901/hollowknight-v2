extends Node3D
## The great cavern (sheet, panel VII): a shaft of light standing through a hanging ring before a city in tiers, a gate alight under it,
## long arcades going down on either hand, rock overhead and black water beneath.

var r
var k
var g
var a
var ring: Node3D
var shafts: Array = []
const RING := Vector3(0, 42.5, 284)
const GATE := Vector3(0, 0, 288)

func far(kind: String, x: float, y: float, z: float, s := 1.0, up := 1.0, yaw := 0.0, o := {}) -> Node3D:
	var q := {"s": Vector3(s, s * up, s), "solid": false, "shadow": false, "vis": 1600.0}
	q.merge(o, true)
	return a.piece(self, kind, r.at(x, y, z), yaw, q)

func build() -> void:
	water()
	city()
	# the arcades: on the right all the way from the gate to the foreground, on the left from the great tower down behind the lit door
	viaduct(Vector3(-37, 30, 288), Vector3(-50, 27, 246), 2)
	viaduct(Vector3(-50, 27, 246), Vector3(-45, 28.5, 138), 4)
	viaduct(Vector3(-50, -3, 246), Vector3(-45, -1.5, 138), 4)      # it stands on an older one
	viaduct(Vector3(37, 30, 290), Vector3(66, 31, 302), 1)
	viaduct(Vector3(66, 31, 300), Vector3(116, 39, 276), 2)
	for e in [[-48, 28.6, 164, 0.62, 1.55, 4], [-45, 28.0, 148, 0.7, 1.15, 10]]:      # what is left of its towers
		far("stump", e[0], e[1], e[2], e[3], e[4], e[5])
	far("slit", 79, 8, 264)
	# under the light: the wall with the gate in it, and the ring
	far("gatewall", GATE.x, 0, GATE.z)
	far("gatewall", GATE.x, -29, GATE.z - 0.6)      # and what it stands on goes on down
	glow_wall(Vector3(0, -17, 292.0), Vector2(13, 26))
	shaft(Vector3(0, -30, 288.4), 23.0, 4.8, 0.7, 0.9)
	for x in [-1.0, 1.0]:      # two of the hooded, as tall as the gate is wide
		a.piece(self, "hooded", r.at(x * 11.6, 0.0, GATE.z - 11.0), 180.0, {"s": 3.1, "solid": false, "vis": 900.0})
		a.piece(self, "keep_d", r.at(x * 11.6, -33.6, GATE.z - 11.0), 0.0, {"s": Vector3(0.75, 0.93, 0.75), "solid": false, "vis": 900.0})
	ring = far("ring", RING.x, RING.y, RING.z, 0.88, 1.0, 0.0, {"swap": {"ae_bronze": "hd_ring", "ae_gold": "hd_ring", "ae_metal_plain": "hd_ring"}})
	shaft(Vector3(0, 30, 306), 190.0, 16.0, 0.14)
	shaft(Vector3(0, 30, 306), 190.0, 6.4, 0.60)
	shaft(Vector3(0, 30, 306), 190.0, 2.6, 1.3)
	shaft(Vector3(0, 0, 289), 23.0, 4.8, 0.9, 0.9)      # what comes out of the gate
	# a lit wall far back in the gate, solid, so that the water has something to give back
	glow_wall(Vector3(0, 12, 294.4), Vector2(13, 26))
	glow_wall(Vector3(79, 15, 268.2), Vector2(5, 18))
	var seed_ := (load("res://assets/environments/frost/fb_crystal_2.glb") as PackedScene).instantiate() as Node3D
	seed_.position = r.at(0, 4.0, 286)
	seed_.scale = Vector3(1.5, 1.25, 1.5)
	for mi in seed_.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = Mats_glow(Color(1.0, 0.72, 0.40), 0.75)
	add_child(seed_)
	# mist lying between one row of the city and the next
	for e in HAZE:
		haze(Vector3(e[0], e[1], e[2]), Vector2(e[3], e[4]), e[5], e[6] if e.size() > 6 else Color("#64667c"))
	dais()
	# x, y, z, strength, reach: gold on every face that looks at the light, dying off to the sides
	for e in [[0, 12, 266, 14.0, 40], [0, 48, 296, 60.0, 130], [-26, 64, 352, 46.0, 90], [26, 64, 352, 46.0, 90], [0, 96, 430, 90.0, 170], [79, 14, 258, 5.0, 24], [0, -8, 276, 14.0, 40]]:
		var l: OmniLight3D = a.light(self, r.at(e[0], e[1], e[2]), Color("#ffa850"), e[3], e[4], 900.0)
		l.omni_attenuation = 1.0
		l.light_specular = 0.2
	roof()
	far("pillar", -19, 17, 204)
	far("pillar", 62, 24, 142, 0.7, 0.62, 12.0)

const HAZE := [[60, 4, 256, 110, 34, 0.34, Color("#3c4256")], [-70, 4, 270, 110, 38, 0.34, Color("#3c4256")], [0, 32, 366, 170, 50, 0.40, Color("#94755c")], [96, 34, 330, 90, 56, 0.40, Color("#484c62")], [-110, 38, 340, 90, 56, 0.40, Color("#584c54")],
	[100, 10, 200, 90, 40, 0.30, Color("#30364a")], [-90, 8, 210, 80, 30, 0.26, Color("#30364a")], [0, 66, 462, 300, 110, 0.42, Color("#a88a70")], [0, 50, 408, 200, 60, 0.30, Color("#8c705c")], [0, -8, 262, 90, 26, 0.45, Color("#7c5c4c")]]

func glow_wall(p: Vector3, size: Vector2) -> void:
	var q := QuadMesh.new()
	q.size = size
	var glow := MeshInstance3D.new()
	glow.mesh = q
	glow.material_override = a._surf("gate_light", {})
	glow.position = r.at(p.x, p.y, p.z)
	glow.rotation_degrees.y = 180.0
	glow.set_meta("no_grain", true)
	add_child(glow)

## Before the gate, over the drop: a round of steps with lights on it, where the two long bridges meet.
func dais() -> void:
	var c: Vector3 = r.at(0, 3, 270)
	a.causeway(self, r.at(38, 8, 249), c + Vector3(8, 0, 0), 6.4)
	a.causeway(self, c + Vector3(-8, 0, 0), r.at(-62, 8, 249), 6.4)
	a.piece(self, "keep_d", c + Vector3(0, -34.6, 0), 45.0, {"s": Vector3(1.25, 1.0, 1.25), "solid": false, "vis": 900.0})
	a.disc(self, c + Vector3(0, 0.0, 0), 10.0, 1.6, a.m("ashlar"))
	a.disc(self, c + Vector3(0, 0.18, 0), 9.0, 0.36, a.m("floor"))
	a.disc(self, c + Vector3(0, 0.52, 0), 6.2, 0.36, a.m("ashlar"))
	for i in 6:
		var t := i * PI / 3.0 + PI / 6.0
		a.piece(self, "brazier" if i % 3 == 0 else "lamp", c + Vector3(sin(t) * 7.6, 0.3, cos(t) * 7.6), 0.0, {"s": 0.8})
	a.light(self, c + Vector3(0, 3.0, 0), Color("#ffb060"), 3.0, 16.0, 260.0)

## Kinds, x, y, z, across, up, turn. Set out from the sheet: a great stepped mass behind the light, a square palace on the right, one tall tower
## with pinnacles on the left, lesser ones going down from it, and beyond them only shapes.
func city() -> void:
	for e in [
			# behind the light: the citadel, seven rows deep, every one higher than the one before it
			["keep_f", 0, 40, 524, 1.8, 1.5], ["keep_f", -44, 34, 512, 1.5, 1.28], ["keep_f", 45, 34, 514, 1.5, 1.22], ["keep_f", -84, 28, 500, 1.4, 0.98], ["keep_f", 86, 28, 502, 1.4, 0.92],
			["tower_g", -21, 70, 516, 1.0, 1.25], ["tower_g", 23, 70, 518, 1.0, 1.2], ["tower_c", -62, 84, 510, 0.8, 0.8], ["tower_c", 64, 80, 510, 0.8, 0.8],
			["keep_a", -42, 28, 462, 1.35, 1.35], ["keep_a", 43, 28, 464, 1.35, 1.28], ["keep_b", -28, 24, 440, 1.2, 1.32], ["keep_b", 29, 24, 440, 1.2, 1.26], ["keep_c", -66, 22, 448, 1.2, 1.1], ["keep_c", 68, 22, 448, 1.2, 1.06],
			["keep_a", -46, 22, 416, 1.1, 1.06], ["keep_a", 47, 22, 416, 1.1, 1.0], ["keep_d", -23.5, 24, 388, 1.0, 1.36], ["keep_d", 23.5, 24, 388, 1.0, 1.36], ["keep_c", -42, 18, 392, 0.86, 1.0], ["keep_c", 44, 18, 392, 0.86, 0.96],
			["keep_d", -37, 14, 372, 1.0, 0.98], ["keep_d", 37, 14, 374, 1.0, 0.95], ["tower_e", -27, 26, 370, 1.5, 1.3], ["tower_e", 27, 26, 370, 1.5, 1.3], ["keep_b", -56, 14, 376, 0.9, 0.92], ["keep_b", 56, 14, 378, 0.9, 0.88],
			# right: the square palace over the Archive, and a slim turret beyond it
			["keep_c", -88, 24, 366, 1.5, 0.86], ["keep_a", -72, 30, 376, 0.9, 0.92], ["keep_b", -112, 24, 370, 1.1, 0.98], ["keep_d", -112, 20, 302, 0.72, 0.92], ["keep_e", -126, 14, 262, 1.4, 1.0], ["keep_c", -140, 18, 400, 1.4, 0.9],
			# left: the tall tower, and the works that come down from it
			["keep_a", 82, 22, 376, 1.12, 1.0], ["tower_c", 82, 58, 376, 0.62, 0.55], ["keep_d", 60, 20, 372, 1.0, 0.95], ["keep_e", 124, 18, 278, 1.5, 1.05], ["keep_d", 114, 30, 276, 0.7, 0.86], ["keep_b", 116, 20, 340, 1.1, 0.8], ["keep_c", 138, 14, 372, 1.3, 0.8], ["keep_e", 150, 20, 232, 1.5, 0.9]]:
		far(e[0], e[1], e[2], e[3], e[4], e[5], e[6] if e.size() > 6 else 0.0)
	for i in 5:      # the curtain that ties the first row together
		far("wall_c", -52 + i * 26, 14, 364 - absf(i - 2.0) * 1.5, 1.0, 0.9)
	for q in [-1.0, 1.0]:
		far("keep_d", q * 41, 2, 290, 0.95, 0.96)

static func Mats_glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.6
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m

## A bank of mist standing up, facing the way Kael comes from.
func haze(p: Vector3, size: Vector2, much: float, col := Color("#7a7490")) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = a._surf("smoke_bank", {"tint": col, "much": much * (1.0 if OS.get_cmdline_user_args().has("--old-fog") else 0.5), "seed": p.x * 0.13 + p.z * 0.07})
	mi.position = r.at(p.x, p.y, p.z)
	mi.rotation_degrees.y = 180.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grain", true)
	add_child(mi)

func viaduct(p: Vector3, q: Vector3, n: int) -> void:
	var d := q - p
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var l := Vector2(d.x, d.z).length() / n
	for i in n:
		var c := p.lerp(q, (i + 0.5) / n)
		a.piece(self, "viaduct_b" if i % 3 == 1 else "viaduct", r.at(c.x, c.y, c.z), yaw, {"s": Vector3(l / 26.0, 1.0, 1.0), "solid": false, "vis": 1600.0, "tilt": Vector3(0, 0, rad_to_deg(atan2(d.y / n, l)))})

func shaft(p: Vector3, h: float, rad: float, gain: float, lo := 0.25) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rad
	c.bottom_radius = rad * 1.05
	c.height = h
	c.radial_segments = 40
	c.cap_top = false
	c.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/light_shaft.gdshader")
	m.set_shader_parameter("gain", gain)
	m.set_shader_parameter("lo", lo)
	mi.material_override = m
	mi.position = r.at(p.x, p.y + h * 0.5, p.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	add_child(mi)
	shafts.append([m, gain])
	return mi

## Rock that hangs. x, how low it comes, z, across, how tall, and how far it leans.
func roof() -> void:
	for e in [[-62, 47, 236, 0.62, 5.0, 3], [-78, 74, 226, 1.0, 4.4, -4], [-52, 80, 250, 0.7, 4.6, 5], [92, 38, 178, 0.9, 5.0, -4], [112, 60, 190, 1.8, 3.6, 3], [74, 74, 172, 0.8, 4.4, 4], [66, 108, 300, 1.2, 2.2, 2],
			[130, 100, 250, 2.0, 2.2, 0], [-140, 96, 300, 2.2, 2.4, 3], [-112, 84, 180, 1.9, 2.4, -5], [66, 96, 60, 1.6, 2.0, 0], [-50, 92, 120, 1.6, 2.2, 0], [-14, 120, 30, 1.8, 1.8, 0]]:
		var n := get_child_count()
		a.crag(self, r.at(e[0], e[1], e[2]), e[0] * 11.0, Vector3.ONE)
		if get_child_count() == n:
			continue
		var mi := get_child(n) as MeshInstance3D
		var box := mi.mesh.get_aabb()
		mi.basis = Basis(Vector3.BACK, deg_to_rad(float(e[5]))) * Basis(Vector3.UP, float(e[0])) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(e[3], float(e[3]) * float(e[4]), e[3]))
		mi.position = r.at(e[0], float(e[1]) + box.end.y * float(e[3]) * float(e[4]), e[2])      # upside down: what was its top is the lowest of it
		mi.visibility_range_end = 0.0

func water() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 540)
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/black_water.gdshader")
	mi.material_override = m
	var at_: Vector3 = r.at(0, 0, 288)
	m.set_shader_parameter("beam", Vector2(at_.x, at_.z))
	mi.position = r.at(0, -18, 260)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	add_child(mi)

func refresh() -> void: pass

func tick(delta: float) -> void:
	ring.rotation.z += delta * 0.012
	var t := Time.get_ticks_msec() * 0.001
	for i in shafts.size():
		(shafts[i][0] as ShaderMaterial).set_shader_parameter("gain", float(shafts[i][1]) * (0.94 + 0.06 * sin(t * 0.6 + i)))
