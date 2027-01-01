extends Node3D
## The Last Night (docs/story/CHAPTER_6): the hall of the Order, burning, at the moment it fell. It is nowhere a player can walk to. The
## Memory Vaults put him in it three times (story/chapter6.gd), and it is only there while somebody is looking.

var r
var k
var g
var a
const C := Vector3(0, 40, 600)
var c: Vector3
var made := false
var set_: Node3D
var doors: Array = []            # the two leaves
var core: OmniLight3D
var orb: MeshInstance3D
var orb_m: StandardMaterial3D
var fires: Array = []

func build() -> void:
	c = r.at(C.x, C.y, C.z)

func show_(on: bool) -> void:
	if on and not made:
		_make()
	if set_ != null:
		set_.visible = on

func refresh() -> void: pass

func _make() -> void:
	made = true
	set_ = Node3D.new()
	set_.name = "TheLastNight"
	add_child(set_)
	a.room(set_, c, Vector3(25, 15.0, 40), [{"side": "n", "center": 0.0, "width": 5.0, "height": 8.4}], "ae_ashlar_dark", "ae_floor", true, 1.0)
	for s in [-1.0, 1.0]:
		for i in 6:
			var z := -16.5 + i * 6.6
			a.piece(set_, "column", c + Vector3(s * 8.6, 0, z), 0.0, {"s": Vector3(0.9, 1.05, 0.9), "solid": false})
			if i < 5:
				a.piece(set_, "ruin_arch", c + Vector3(s * 11.6, 0.0, z + 3.3), 90.0, {"s": Vector3(0.36, 0.62, 0.4), "solid": false})
				a.slab(set_, c + Vector3(s * 12.3, 9.0, z + 3.3), Vector3(0.12, 7.0, 2.6), "ae_pane_lit" if (i + int(s)) % 3 else "ae_dark", 0.0, false)
		for i in 3:
			a.flag(set_, c + Vector3(s * 7.5, 10.6, -13.2 + i * 13.2), 90.0, 1.7, 5.2)
		for i in 7:      # rafters
			a.slab(set_, c + Vector3(s * 6.0, 12.6 + 0.0 * i, -18 + i * 6.0), Vector3(13.4, 0.5, 0.6), "ae_board", 0.0, false).rotation_degrees.z = s * -14.0
	# the ring the Order stands in
	a.disc(set_, c + Vector3(0, 0.10, 0), 6.2, 0.14, a.m("floor_dark"), 5.2, 48)
	a.disc(set_, c + Vector3(0, 0.08, 0), 3.0, 0.10, a.m("metal_plain"), 2.7, 48)
	for i in 7:
		var p := seat(i)
		a.disc(set_, p + Vector3.UP * 0.12, 0.75, 0.10, a.m("floor_dark"), 0.0, 20)
	for i in 5:
		a.disc(set_, c + Vector3(0, 0.12 + 0.2 * i, 15.4), 5.4 - i * 0.7, 0.22, a.m("floor_dark"), 0.0, 32)
	a.piece(set_, "throne", c + Vector3(0, 1.0, 16.8), 180.0, {"s": 0.5, "solid": false})
	# the doors
	for s in [-1.0, 1.0]:
		var h: Node3D = a.holder(set_, "Leaf%d" % int(s), c + Vector3(s * 2.5, 0, -20.0))
		a.slab(h, Vector3(-s * 1.25, 8.2, 0), Vector3(2.45, 8.2, 0.28), "ae_board", 0.0, false)
		for y in [1.3, 4.2, 7.1]:
			a.slab(h, Vector3(-s * 1.2, y, 0.18), Vector3(2.3, 0.26, 0.10), "ae_metal_plain", 0.0, false)
		doors.append(h)
	# fire: along the walls, up the hangings, in the roof
	for e in [[-10.8, 0.1, -11.0, 1.9], [10.6, 0.1, -3.0, 2.2], [-10.6, 0.1, 6.5, 2.3], [10.8, 0.1, 11.0, 1.8], [-6.8, 0.1, 17.2, 1.7], [6.9, 0.1, 17.4, 1.6], [-7.6, 11.0, -6.0, 1.6], [7.4, 11.0, 4.0, 1.7], [9.8, 0.1, -16.8, 1.4], [-9.6, 0.1, -17.2, 1.3]]:
		a.fire(set_, c + Vector3(e[0], e[1], e[2]), e[3], 5.0)
	for e in [[-6, 7, -8, 4.2], [6, 7, 2, 4.2], [-5, 8, 12, 3.8]]:
		var l: OmniLight3D = a.light(set_, c + Vector3(e[0], e[1], e[2]), Color("#ff8a3c"), e[3], 19.0, 200.0)
		fires.append([l, e[3], e[2]])
	for e in [[-5.6, -11, 40], [4.8, 7.6, 160], [-9.0, 1.5, 300], [6.4, -9.5, 210]]:
		a.piece(set_, "rubble", c + Vector3(e[0], 0.05, e[1]), e[2], {"s": 0.7, "solid": false})
	core = a.light(set_, c + Vector3(0, 1.5, 0), Color("#ffe6b0"), 3.0, 14.0, 200.0)
	orb = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	orb.mesh = sm
	orb_m = StandardMaterial3D.new()
	orb_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_m.albedo_color = Color(2.6, 2.1, 1.2)
	orb.material_override = orb_m
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_.add_child(orb)
	orb.position = c + Vector3(0, 2.7, 0)

## The seven places of the ring. The seventh is by the door, and nobody is standing in it.
func seat(i: int) -> Vector3:
	var t := PI + TAU * float(i + 1) / 7.0
	return c + Vector3(sin(t), 0, cos(t)) * 5.7

func gape(u: float) -> void:
	for i in doors.size():
		(doors[i] as Node3D).rotation.y = (1.0 if i == 0 else -1.0) * 1.75 * u

func tick(_delta: float) -> void: flicker()
func flicker() -> void:
	if set_ == null or not set_.visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	for e in fires:
		(e[0] as OmniLight3D).light_energy = float(e[1]) * (0.82 + 0.12 * sin(t * 9.0 + e[2]) + 0.10 * sin(t * 23.0 + 2.0 * e[2]))
