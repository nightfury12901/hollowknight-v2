extends Node3D
## The old stone city of Vareth, after the user's five-panel sheet: banner towers at the forest's edge, the high
## viaducts, Hearthward's stone quarter, root vaults over the Sanctum's cut, ruins round the Basin, broken towers over
## the trees. Built last and scenery only: no quest, puzzle, record or road is placed or moved here.
## Kit: tools/blender/build_vareth_city.py. `--old-vareth` leaves all of it out.

const Art := preload("res://scripts/world/vareth/vareth_art.gd")

var r
var k
var g
var v
var stood: Array[Vector3] = []

func build() -> void:
	if not Art.cut():
		return
	for n in r.find_children("*", "Node3D", true, false):
		if n.is_in_group("interactables") and (n as Node3D).is_inside_tree():
			stood.append((n as Node3D).global_position)
	_entrance()
	_hearthward()
	_sanctum()
	_basin()
	_skyline()

func _low(x: float, z: float, d: float) -> float:
	var y := INF
	for a in range(8):
		y = minf(y, v.terrain.height_at(x + cos(a * PI / 4.0) * d, z + sin(a * PI / 4.0) * d))
	return minf(y, v.terrain.height_at(x, z))

## Nothing may stand on a road, in water, or against something Kael can use.
func _free(x: float, z: float, d: float) -> bool:
	if v._on_road(x, z, d + 1.5) or v._in_water(x, z):
		return false
	for q in stood:
		if Vector2(q.x - x, q.z - z).length() < d + 2.0:
			return false
	return true

func _stand(kind: String, x: float, z: float, yaw: float, s: float, size: Vector3, clear := 0.0, sink := 0.1) -> Node3D:
	var rad := maxf(size.x, size.z) * 0.5
	if not _free(x, z, rad):
		print("VCITY blocked ", kind, " ", Vector2(x, z))
		return null
	v.clear(Vector2(x, z), rad + 1.5 + clear)
	var p := Vector3(x, _low(x, z, rad * 0.8) - sink, z)
	k.collider(self, size, p + Vector3(0, size.y * 0.5 - 1.0, 0), Vector3(0, yaw, 0))
	return Art.city(self, kind, p, yaw, s)

static func _yaw(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))

## A high viaduct of 26 m bays from a toward b, its deck at y; piers get colliders.
func _viaduct(a: Vector2, b: Vector2, y: float, bays: int, s := 1.0) -> void:
	var d := (b - a).normalized()
	var yaw := rad_to_deg(atan2(-d.y, d.x))
	for i in range(bays):
		var c := a + d * 26.0 * s * (i + 0.5)
		Art.city(self, "vc_viaduct", Vector3(c.x, y, c.y), yaw, s)
	for i in range(bays + 1):
		var c := a + d * 26.0 * s * i
		v.clear(c, 5.0)
		var gy: float = v.terrain.height_at(c.x, c.y)
		k.collider(self, Vector3(7.4 * s, 16.0, 10.0 * s), Vector3(c.x, gy + 6.0, c.y), Vector3(0, yaw, 0))

# ================================================================== the way in
func _entrance() -> void:
	# Two pairs of banner towers, and the wardens' gate between them.
	for e in [[-209.0, -4.8, 7.0], [-231.5, -6.8, 7.4]]:
		for s: float in [-1.0, 1.0]:
			_stand("vc_pylon", e[0], e[1] + s * float(e[2]), -90.0, 1.0, Vector3(3.4, 15.0, 3.4), 4.0)
		v.clear(Vector2(e[0], e[1]), 9.0)
	var gz := -6.25
	var gy := _low(-222.0, gz, 2.0) - 0.3
	v.clear(Vector2(-222.0, gz), 12.0)
	Art.city(self, "vc_gate", Vector3(-222.0, gy, gz), -90.0, 1.12)
	for s: float in [-1.0, 1.0]:
		k.collider(self, Vector3(3.4, 12.0, 4.2), Vector3(-222.0, gy + 5.0, gz + s * 5.4))
	# Its broken curtain wall, off the road on both sides.
	for e in [[-222.0, 5.6, "vc_great_arch_broken"], [-222.0, -18.4, "vc_great_arch_broken"]]:
		var p := Vector3(e[0], _low(e[0], e[1], 3.5) - 0.6, e[1])
		if v._on_road(e[0], e[1], 5.0):
			continue
		v.clear(Vector2(e[0], e[1]), 5.0)
		Art.city(self, e[2], p, -90.0)
		for s: float in [-4.2, 4.2]:
			k.collider(self, Vector3(2.8, 12.0, 1.6), p + Vector3(0, 5.0, s))
	for e in [[-209.0, -4.8, 0.72], [-231.5, -6.8, 0.76]]:
		Art.city(self, "vc_chain", Vector3(e[0], _low(e[0], e[1], 6.0) + 13.4, e[1]), 90.0, float(e[2]) * 0.93)
	# The old high road strides over the way to the toll bridge.
	_viaduct(Vector2(-214.0, 26.0), Vector2(-266.0, 26.0), 24.0, 2)

# ================================================================== Hearthward's stone quarter
func _hearthward() -> void:
	var c := Vector2(-320.0, 10.0)
	for e in [["vc_house_a", -283.0, -19.0, 1.0], ["vc_house_b", -281.0, 15.0, 1.05], ["vc_house_a", -312.0, -46.0, 1.08], ["vc_house_c", -329.0, -47.0, 1.1], ["vc_house_a", -363.0, 6.0, 1.05],
			["vc_house_b", -322.0, 54.0, 1.0], ["vc_house_c", -305.0, 52.0, 1.05], ["vc_house_c", -287.0, -33.0, 1.05]]:
		var d := Vector3(c.x - e[1], 0, c.y - e[2])
		var s: float = e[3]
		var n := _stand(e[0], e[1], e[2], _yaw(d), s, Vector3(7.8, 9.0, 6.6) * s, 2.0)
		if n != null:
			k.light(self, n.position + d.normalized() * 5.0 + Vector3(0, 2.8, 0), Color("#ffb060"), 0.9, 9.0)
	_stand("vc_watch_l", -284.0, 33.0, -90.0, 1.0, Vector3(7.6, 24.0, 7.6), 3.0)
	_stand("vc_watch_l", -347.0, -52.0, 30.0, 0.9, Vector3(7.0, 24.0, 7.0), 3.0)
	# The amber awning over the common fire.
	var f := Vector3(-320.0, v.terrain.height_at(-320.0, 1.0), 1.0)
	Art.city(self, "vc_canopy", f, -4.4, 1.15)
	k.light(self, f + Vector3(0, 2.4, 0), Color("#ff9d4a"), 1.4, 9.0)
	for i in range(8):
		var a := TAU * (i + 0.5) / 8.0 + deg_to_rad(4.4)
		if v._on_road(f.x + cos(a) * 3.55, f.z + sin(a) * 3.55, 1.4):
			continue      # the road runs in under the cloth
		k.collider(self, Vector3(0.16, 3.0, 0.16), f + Vector3(cos(a) * 3.55, 1.5, sin(a) * 3.55))
	# The western viaduct, seen from the square over the roofs; the Sanctum road passes under it.
	_viaduct(Vector2(-374.0, -41.0), Vector2(-374.0, 37.0), 25.0, 3)

# ================================================================== the Rootbound Sanctum's cut
func _sanctum() -> void:
	for e in [[-399.0, 1.12, 90.0], [-410.0, 1.25, 86.0]]:
		var y: float = v.terrain.height_at(e[0], 30.0)
		var n := Art.city(self, "vc_root_vault", Vector3(e[0], y - 0.4, 30.0), e[2], e[1])
		for m in n.find_children("*", "MeshInstance3D", true, false):
			if not String(m.name).begins_with("Leaves"):
				(m as MeshInstance3D).material_override = Art.mat("vc_root")
	# What the tree keeps shines up through the tower.
	var top := Vector3(-430.6, 27.0, 30.0)
	for e in [[0.5, 0.5], [1.5, 0.14]]:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = float(e[0]) * 0.7
		cy.bottom_radius = e[0]
		cy.height = 70.0
		cy.radial_segments = 16
		cy.cap_top = false
		cy.cap_bottom = false
		mi.mesh = cy
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.25, 0.95, 0.75, e[1])
		m.disable_fog = true
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = top + Vector3(0, 35.0, 0)
		add_child(mi)
	for e in [Vector3(-421.0, 0.5, 26.0), Vector3(-421.0, 0.5, 34.0), Vector3(-406.0, 2.0, 22.0), Vector3(-406.0, 2.0, 38.0)]:
		k.light(self, e, Color("#4fe0b8"), 1.5, 10.0)

# ================================================================== ruins round the Basin
func _basin() -> void:
	var S: Node3D = r.location("Sanctum")
	if S == null:
		return
	var c: Vector3 = S.arena_center()
	var n := 18
	for i in range(n):
		var a := TAU * i / n
		var u := Vector3(cos(a), 0, sin(a))
		var p := c + u * 26.6
		if Vector2(p.x - S.EXIT.x, p.z - S.EXIT.z).length() < 9.0 or Vector2(p.x - S.TRUNK.x, p.z - S.TRUNK.z).length() < 12.0:
			continue
		Art.city(self, "vc_great_arch_broken" if i % 3 == 1 else "vc_great_arch", Vector3(p.x, c.y - 0.6, p.z), _yaw(-u), 1.03, 0.0, false)

# ================================================================== broken towers over the trees
func _skyline() -> void:
	for q in [Vector3(-404, -98, 9), Vector3(-412, -103, 11), Vector3(-400, -106, 8)]:      # the Grove opens to the road
		v.clear(Vector2(q.x, q.y), q.z)
	for e in [["vc_spire", -263.0, -44.0, 1.0, 9.6], ["vc_spire_low", -262.0, 40.0, 1.0, 10.0], ["vc_spire_far", -300.0, -78.0, 1.0, 13.0], ["vc_spire_far", -392.0, -14.0, 1.05, 13.0],
			["vc_spire_low", -384.0, 58.0, 1.1, 11.0], ["vc_spire_far", -292.0, 78.0, 0.9, 12.0], ["vc_spire_far", -378.0, 160.0, 1.0, 13.0],
			["vc_spire_low", -330.0, 150.0, 1.1, 11.0], ["vc_spire_far", -345.0, -112.0, 1.0, 13.0], ["vc_spire_low", -398.0, -72.0, 1.0, 10.0], ["vc_spire", -205.0, -44.0, 0.9, 9.0]]:
		_stand(e[0], e[1], e[2], float(int(e[1] * 7.0) % 4) * 90.0, e[3], Vector3(e[4], 26.0, e[4]), 1.0, 1.0)

func refresh() -> void:
	pass

func tick(_delta: float) -> void:
	pass
