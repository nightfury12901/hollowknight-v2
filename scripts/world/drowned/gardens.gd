extends Node3D
## The Abyssal Gardens: a flooded crater of coral with a tree in the middle that is all listening and no leaves. Three singing shells on the
## bed wake its roots. One lies open, one is in a ring where the water runs hard (it can be entered with the current and not against it),
## one is in a drowned rotunda where the eel-lamps hang.

var r
var k
var g
var a
var shells: Array = []
var eels: Array = []             # {"n", "c", "r", "s", "t", "y"}
var weeds: Array = []
var jelly: Array = []
var tree_l: Array = []
var pin: Node3D
var fight: Array = []
var _zap := 0.0

const C := Vector2(124, 224)
const TOP := 13.4

func build() -> void:
	r.waystone(self, r.at(86, 13.0, 196), 250.0, "The Gardener's Rest")
	a.piece(self, "gazebo", r.on(80, 203, -0.2), 0.0, {"s": 0.6})
	a.piece(self, "gazebo", r.on(118, 270, -0.2), 0.0, {"s": 0.62})
	r.record(self, r.on(76.5, 197, 0.0), "d_gardener", "note", 120.0)
	r.record(self, r.on(122, 262, 0.0), "d_shells", "stone", 200.0)
	_tree()
	_bed()
	# x, z, what is around it
	_shell(0, Vector2(98, 214))
	_shell(1, Vector2(146, 204))
	_shell(2, Vector2(128, 254))
	_ring()
	_rotunda()
	_cave()
	refresh()

func _tree() -> void:
	var p: Vector3 = r.on(C.x, C.y, 0.0)
	# trunk: seven coral stems leaning together, and great open ears of shell
	for i in 7:
		var an := TAU * i / 7.0
		var o := Vector3(cos(an), 0, sin(an)) * 1.9
		a.piece(self, "coral_1", p + o - Vector3(0, 0.6, 0), rad_to_deg(-an) + i * 13.0, {"s": Vector3(2.2, 4.2 + 0.7 * (i % 3), 2.2), "tilt": Vector3(sin(an) * -9.0, 0, cos(an) * 9.0), "solid": false, "vis": 600.0, "swap": {"dk_coral_a": "dk_coral_c", "dk_coral_b": "dk_coral_c"}})
	k.collider(self, Vector3(4.2, 9, 4.2), p + Vector3(0, 4.0, 0))
	for i in 16:
		var an := i * 2.4
		var hgt := 7.5 + i * 0.62
		var e := Vector3(cos(an), 0, sin(an)) * (5.4 - i * 0.14)
		var s: MeshInstance3D = k.sphere(self, 1.0, p + e + Vector3(0, hgt, 0), a.m("coral_b" if i % 3 else "coral_c"))
		s.scale = Vector3(1.9, 0.22, 1.3)
		s.rotation = Vector3(0.5, -an, 0.25)
		var stem: MeshInstance3D = a.slab(self, p + e * 0.5 + Vector3(0, hgt - 1.2, 0), Vector3(0.24, 0.24, e.length()), "ae_coral_c", 0.0, false)
		stem.look_at_from_position(p + e * 0.5 + Vector3(0, hgt - 0.7, 0), p + e + Vector3(0, hgt, 0), Vector3.UP)
		var b: MeshInstance3D = k.sphere(self, 0.16, p + e * 1.12 + Vector3(0, hgt - 1.0, 0), a.m("glow"))
		b.scale = Vector3(1, 1.7, 1)
		tree_l.append(b)
	tree_l.append(a.light(self, p + Vector3(0, 6.0, 0), Color("#7ff0dc"), 3.0, 24.0, 160.0))
	# roots, down into the water; they light as the shells are woken
	for i in 9:
		var an := TAU * i / 9.0 + 0.2
		var d := Vector3(cos(an), 0, sin(an))
		var q: Vector3 = p + d * 11.4
		var root: MeshInstance3D = a.slab(self, (p + q) * 0.5, Vector3(0.55, 0.45, 9.0), "ae_coral_c", rad_to_deg(atan2(d.x, d.z)), false)
		root.position.y = p.y + 0.16
	pin = a.holder(self, "Pin", p + Vector3(-3.4, 0, -3.4))
	a.piece(pin, "plinth", Vector3.ZERO, 0.0, {"s": 0.2, "solid": false})
	a.slab(pin, Vector3(0, 1.6, 0), Vector3(0.14, 0.9, 0.14), "ae_bronze", 0.0, false)
	k.sphere(pin, 0.13, Vector3(0, 1.7, 0), a.m("glow"))
	a.light(pin, Vector3(0, 1.8, -0.5), Color("#ffd89a"), 1.1, 5.0)
	r.interact(pin, Vector3(0, 0, -1.2), "Take", "the wheel-pin", func(gm):
		GameState.set_flag("garden.pin")
		r.give("quest.d_pin", 1)
		gm.show_toast("The tree has held it so long that the bronze has the shape of its fingers. It lets go.", Color("#a8f0dc"), 5.0)
		refresh()
		Quests.evaluate()
		gm.save_now(""), {"id": "garden:pin", "radius": 2.4, "color": Color("#ffd89a"), "condition": func(): return GameState.has_flag("garden.awake") and not GameState.has_flag("garden.pin") and fight.is_empty()})

## What grows on the bed of it.
func _bed() -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = 515
	for i in 64:
		var an := rg.randf() * TAU
		var d := sqrt(rg.randf()) * 42.0
		var q := C + Vector2(cos(an), sin(an)) * d
		var y: float = r.terrain.height_at(q.x, q.y + r.Z0)
		if y > 6.0 or q.distance_to(Vector2(98, 214)) < 4.0 or q.distance_to(Vector2(146, 204)) < 8.5 or q.distance_to(Vector2(128, 254)) < 9.0:
			continue
		a.piece(self, "coral_%d" % (i % 3), r.at(q.x, y - 0.2, q.y), rg.randf() * 360.0, {"s": rg.randf_range(0.6, 1.9), "vis": 100.0, "solid": i % 2 == 0, "shadow": false})
	for i in 30:      # weed, tall and slow
		var an := rg.randf() * TAU
		var q := C + Vector2(cos(an), sin(an)) * rg.randf_range(14.0, 42.0)
		var y: float = r.terrain.height_at(q.x, q.y + r.Z0)
		if y > 5.0:
			continue
		var h: Node3D = a.holder(self, "", r.at(q.x, y, q.y))
		for j in 4:
			var hh := rg.randf_range(3.5, 7.0)
			var st := SurfaceTool.new()      # one long blade, twisting as it goes up
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var last := []
			for n in 13:
				var u := n / 12.0
				var tw := u * 2.6 + j
				var c := Vector3(0.35 * sin(u * 5.0 + j), u * hh, 0.3 * sin(u * 4.0 + j * 2.0))
				var w := Vector3(cos(tw), 0, sin(tw)) * (0.15 * sin(minf(u * 1.4 + 0.15, 1.0) * PI * 0.5) * (1.0 - u * u) + 0.01) * (1.0 + 0.3 * sin(u * 30.0))
				var row := [c - w, c + w]
				if n > 0:
					for v in [last[0], last[1], row[1], last[0], row[1], row[0]]:
						st.add_vertex(v)
				last = row
			st.generate_normals()
			var qm := st.commit()
			var mi := MeshInstance3D.new()
			mi.mesh = qm
			mi.material_override = _weed()
			mi.position = Vector3(rg.randf_range(-0.7, 0.7), 0, rg.randf_range(-0.7, 0.7))
			mi.rotation.y = rg.randf() * TAU
			mi.visibility_range_end = 90.0
			h.add_child(mi)
		weeds.append(h)
	for e in [[108, 238, 5], [140, 232, 6], [112, 206, 4], [150, 222, 5], [134, 192, 6]]:
		a.light(self, r.at(e[0], e[2], e[1]), [Color("#6fe0d0"), Color("#a88fe8"), Color("#7fb8f0")][int(e[0]) % 3], 1.6, 13.0, 90.0)
	for i in 9:      # drifting bells of light
		var h: Node3D = a.holder(self, "", r.at(C.x + cos(i * 2.2) * (14.0 + i * 2.4), 5.0 + fmod(i * 1.7, 5.0), C.y + sin(i * 2.2) * (14.0 + i * 2.4)))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = [Color(0.55, 0.95, 0.9, 0.34), Color(0.72, 0.6, 1.0, 0.34)][i % 2]
		var hs := SphereMesh.new()
		hs.radius = 0.55
		hs.height = 0.6
		hs.is_hemisphere = true
		hs.radial_segments = 18
		var mi := MeshInstance3D.new()
		mi.mesh = hs
		mi.material_override = m
		h.add_child(mi)
		for j in 6:
			var t := QuadMesh.new()
			t.size = Vector2(0.05, 1.5)
			t.center_offset.y = -0.75
			var tm := MeshInstance3D.new()
			tm.mesh = t
			tm.material_override = m
			tm.position = Vector3(cos(j * 1.05), 0, sin(j * 1.05)) * 0.36
			tm.rotation.y = j * 0.7
			h.add_child(tm)
		jelly.append(h)

var _weed_m: StandardMaterial3D
func _weed() -> StandardMaterial3D:
	if _weed_m == null:
		_weed_m = StandardMaterial3D.new()
		_weed_m.albedo_color = Color("#142c1c")
		_weed_m.roughness = 0.55
		_weed_m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_weed_m.backlight_enabled = true
		_weed_m.backlight = Color("#22401f")
	return _weed_m

func _shell(i: int, q: Vector2) -> void:
	var p: Vector3 = r.on(q.x, q.y, 0.0)
	var h: Node3D = a.holder(self, "Shell%d" % i, p, atan2(q.x - C.x, q.y - C.y) * 57.3)
	var lid: Node3D = a.holder(h, "Lid", Vector3(0, 0.4, 0.9))
	for s in 2:
		var parent_: Node3D = h if s == 0 else lid
		for j in 9:      # ribs of a great clam
			var an := (j - 4) * 0.30
			var len_ := 2.0 - absf(j - 4) * 0.10
			var rib: MeshInstance3D = k.sphere(parent_, 1.0, Vector3(sin(an) * len_ * 0.5, 0.28 if s == 0 else 0.0, (0.9 if s == 0 else 0.0) - cos(an) * len_ * 0.5), a.m("coral_bone"))
			rib.scale = Vector3(0.24, 0.15, len_ * 0.56)
			rib.rotation.y = -an
	var pearl: MeshInstance3D = k.sphere(h, 0.34, Vector3(0, 0.75, -0.1), a.m("glow"))
	var l: OmniLight3D = a.light(h, Vector3(0, 1.4, -0.3), Color("#9ff8e4"), 0.5, 9.0, 90.0)
	shells.append({"lid": lid, "pearl": pearl, "light": l, "at": p})
	r.interact(h, Vector3(0, 0.6, -1.2), "Touch", "the singing shell", func(_gm): _sing(i), {"id": "garden:shell%d" % i, "radius": 2.8, "height": 1.3, "color": Color("#a8f0dc"), "condition": func(): return not GameState.has_flag("garden.shell%d" % i)})

func _sing(i: int) -> void:
	GameState.set_flag("garden.shell%d" % i)
	g.play_chime(0.3 + 0.2 * i)
	g.combat.fx.ring(shells[i]["at"] + Vector3.UP * 0.6, 7.0, Color(0.6, 1.0, 0.9, 0.8), 1.6)
	var n := range(3).filter(func(j): return GameState.has_flag("garden.shell%d" % j)).size()
	refresh()
	if n < 3:
		g.show_toast(["", "It hums one note and holds it. Far overhead a root of the tree begins to shine.", "Two notes now, and they lean on each other. The tree has turned its ears this way."][n], Color("#a8f0dc"), 5.0)
	else:
		GameState.set_flag("garden.awake")
		refresh()
		g.show_toast("Three notes, and it is a tune, and you know it. You have been humming it since the Sanctuary.", Color("#a8f0dc"), 6.0)
		g.save_now("")
	Quests.evaluate()

## Hard water: a ring of columns with the current running round and in through one gap.
func _ring() -> void:
	var q := Vector2(146, 204)
	for i in 10:
		var an := TAU * i / 10.0
		if i == 7:      # the gap, on the north side
			continue
		var p := q + Vector2(cos(an), sin(an)) * 7.0
		a.piece(self, "column", r.on(p.x, p.y, -0.4), 0.0, {"s": Vector3(1.0, 0.9 + 0.2 * (i % 3), 1.0)})
		var o := q + Vector2(cos(an + 0.314), sin(an + 0.314)) * 6.8
		if i != 6:
			a.block(self, r.on(o.x, o.y, -0.6), Vector3(3.8, 4.4 + (i % 3) * 0.7, 0.7), "ae_ashlar_dark", -rad_to_deg(an + 0.314) + 90.0)
	var y: float = r.on(q.x, q.y).y
	var gap := q + Vector2(cos(TAU * 0.68), sin(TAU * 0.68)) * 7.0
	# over the walls the water pours outward; through the gap it goes in
	r.water.pushes.append({"box": AABB(r.at(q.x - 7.5, y + 4.0, q.y - 7.5), Vector3(15, 9, 15)), "v": Vector3(3.6, 1.4, 3.6)})
	r.water.pushes.append({"box": AABB(r.at(gap.x - 2.4, y - 1.0, gap.y - 5.0), Vector3(4.8, 5.0, 8.0)), "v": Vector3(0.5, 0, 2.4)})
	for i in 7:      # what it carries, so that it can be seen
		var s: MeshInstance3D = k.sphere(self, 0.07, r.at(gap.x, y + 1.2, gap.y), a.m("glow"))
		drift.append([s, gap, y + 0.6 + 0.35 * i, i / 7.0])
	a.light(self, r.at(gap.x, y + 3.0, gap.y - 1.5), Color("#8fd8ff"), 1.3, 8.0)
var drift: Array = []

func _rotunda() -> void:
	var q := Vector2(128, 254)
	for i in 12:
		var an := TAU * i / 12.0
		var p := q + Vector2(cos(an), sin(an)) * 7.6
		a.piece(self, "column", r.on(p.x, p.y, -0.3), 0.0, {"s": Vector3(0.9, 0.85, 0.9)})
	a.disc(self, r.on(q.x, q.y, 7.6), 8.6, 0.9, a.m("ashlar"), 4.2)
	for i in 4:
		var h: Node3D = a.holder(self, "Eel%d" % i)
		var m := StandardMaterial3D.new()
		m.emission_enabled = true
		m.albedo_color = Color("#101c22")
		m.emission = Color("#ffd27a")
		m.emission_energy_multiplier = 3.0
		k.sphere(h, 0.20, Vector3(0, 0.55, -0.9), m)
		for j in 7:
			var s: MeshInstance3D = k.sphere(h, 0.26 - j * 0.026, Vector3(0, 0, j * 0.34), a.m("dark"))
			s.name = "Seg%d" % j
		a.light(h, Vector3(0, 0.5, -0.9), Color("#ffc870"), 1.5, 6.0, 70.0)
		eels.append({"n": h, "c": q, "r": 3.4 + 1.5 * (i % 2), "s": 0.7 if i % 2 == 0 else -0.55, "t": i * 1.57, "y": r.on(q.x, q.y).y + 1.3 + 1.3 * (i / 2)})

func _cave() -> void:
	# a hollow under the gardener's island; the light in it is the only sign
	var p: Vector3 = r.on(92, 206, 0.0)
	for e in [[-3.0, 0, 20.0], [3.0, 0, 160.0], [0, 2.6, 90.0]]:
		a.crag(self, p + Vector3(e[0], -0.6, e[1]), e[2], Vector3.ONE * 0.14)
	a.cache(self, p + Vector3(0, 0, 0.4), 200.0, "d_garden", {"mat.sea_pearl": 1, "consumable.ember_draught": 1}, 70, "a chest grown shut")
	a.light(self, p + Vector3(0, 1.8, -1.2), Color("#b8a0ff"), 1.4, 7.0)

func refresh() -> void:
	var n := 0
	for i in shells.size():
		var on := GameState.has_flag("garden.shell%d" % i)
		n += int(on)
		(shells[i]["lid"] as Node3D).rotation_degrees.x = 62.0 if on else 24.0
		(shells[i]["light"] as OmniLight3D).light_energy = 2.4 if on else 0.8
	for i in tree_l.size():
		if tree_l[i] is OmniLight3D:
			(tree_l[i] as OmniLight3D).light_energy = 0.8 + n * 1.1
		else:
			(tree_l[i] as Node3D).visible = i < 5 + n * 4
	if pin != null:
		pin.visible = GameState.has_flag("garden.awake") and not GameState.has_flag("garden.pin")

func tick(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var p: Vector3 = g.player.global_position
	var q := Vector2(p.x, p.z - r.Z0)
	if q.distance_to(C) > 95.0:
		return
	for i in weeds.size():
		(weeds[i] as Node3D).rotation = Vector3(0.12 * sin(t * 0.6 + i), 0, 0.12 * cos(t * 0.5 + i * 1.3))
	for i in jelly.size():
		var b := 0.5 + 0.5 * sin(t * 1.4 + i)
		(jelly[i] as Node3D).scale = Vector3(1.0 + 0.16 * b, 1.0 - 0.18 * b, 1.0 + 0.16 * b)
		(jelly[i] as Node3D).position.y += delta * 0.22 * cos(t * 0.4 + i)
		(jelly[i] as Node3D).visible = (jelly[i] as Node3D).position.y < r.water.level("sea") - 0.4
	for e in drift:
		var k_ := fmod(t * 0.32 + float(e[3]), 1.0)
		(e[0] as Node3D).position = r.at(e[1].x + sin(k_ * 7.0 + e[3] * 9.0) * 0.8, e[2], e[1].y - 4.0 + k_ * 9.0)
	_zap = maxf(0.0, _zap - delta)
	for e in eels:
		e["t"] += delta * float(e["s"])
		var n: Node3D = e["n"]
		var an: float = e["t"]
		n.position = r.at(e["c"].x + cos(an) * float(e["r"]), float(e["y"]) + 0.4 * sin(an * 2.0), e["c"].y + sin(an) * float(e["r"]))
		n.rotation.y = -an + (PI if float(e["s"]) > 0.0 else 0.0)
		for j in 7:
			(n.get_node("Seg%d" % j) as Node3D).position.x = 0.16 * sin(t * 5.0 - j * 0.9) * (0.3 + j * 0.14)
		if _zap <= 0.0 and r.water.swim and n.global_position.distance_to(p) < 1.5:
			_zap = 1.4
			g.hazard_damage(10.0, "THE LAMP BITES")
			g.player.velocity += (p - n.global_position).normalized() * 9.0
			g.combat.fx.flash(n.global_position, Color("#ffe8a0"), 4.0, 6.0)
	# three notes, and everything in the dark has heard them too
	if GameState.has_flag("garden.awake") and not GameState.has_flag("garden.fought"):
		if fight.is_empty() and q.distance_to(C) < 9.5 and p.y > TOP and g.can_travel():
			for e in [[-7, 3, 90], [6, 6, 300], [3, -7, 200], [-4, 8, 30]]:
				var f = g.combat_dir.spawn_single("abyssal_stalker", Vector2(C.x + e[0], C.y + e[1] + r.Z0), e[2], {})
				if f != null:
					fight.append(f)
					f.wake.call_deferred()
		elif not fight.is_empty():
			fight = fight.filter(func(f): return is_instance_valid(f.body) and f.state != "dead")
			if fight.is_empty():
				GameState.set_flag("garden.fought")
				g.save_now("")
