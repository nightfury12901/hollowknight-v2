extends Node3D
## 8. The Forgotten Grove (optional): a ring of stumps from a deliberate old clearing (canon) round a
## stone shrine basin on a spring. A living root road crosses the basin; dead growth chokes it.
## Side quest Roots Around the Shrine: read which roots are road and which are dead, and clear only
## the dead (Nera's "A Living Boundary" made concrete). Hidden area: a hollow stump with a ladder
## down to a sealed root chamber.

var r
var k
var g
var v

const C := Vector2(-415.0, -120.0)

var dead_roots: Array = []
var live_roots: Array = []
var spring_water: MeshInstance3D
var cy := 5.0

func build() -> void:
	r.add_zone("The Forgotten Grove", Vector3(-440, -20, -150), Vector3(-390, 40, -95), "zone.vareth.grove")
	cy = v.terrain.height_at(C.x, C.y)
	v.clear(C, 17.0)
	_stumps()
	_shrine()
	_hidden_stump()
	_region_colonnade()
	v.forest(Vector2(-465, -195), Vector2(-370, -100), 12.0, {"broadleaf_giant_b": 2, "broadleaf_mid_a": 2, "dead_blackened": 1})
	v.cover(Vector2(-440, -150), Vector2(-390, -95), 6.0, {"lady_fern": 5, "mossy_stump": 2, "icelandic_moss_clusters": 3})
	refresh()

## Region pass 4: the grove's ancient boundary, a ring of warden colonnade bays at the clearing's
## edge, some standing, some fallen, roots through all of them. Columns carry colliders.
func _region_colonnade() -> void:
	if not v.has_region_piece("vr_grove_arc_a") or v.VarethArt.has("vk_arcade"):   # landmarks.gd builds the arcade
		return
	for i in range(9):
		if i == 2 or i == 6:
			continue   # open sides where the old paths come in
		var a := TAU * (float(i) + 0.5) / 9.0
		var p := Vector3(C.x + cos(a) * 17.5, 0.0, C.y + sin(a) * 17.5)
		p.y = v.terrain.height_at(p.x, p.z) - 0.2
		var yaw := -rad_to_deg(a) + 90.0
		var broken := i % 3 == 1
		v.arch(self, "vr_grove_arc_b" if broken else "vr_grove_arc_a", p, yaw, 1.0, "")
		for sx in [-1.0, 1.0]:
			var off := Vector3(sx * 2.4, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(yaw))
			k.collider(self, Vector3(1.0, 5.0 if not (broken and sx > 0.0) else 2.5, 1.0), p + off + Vector3(0, 2.5, 0))

func _stumps() -> void:
	for i in range(13):
		var a := TAU * float(i) / 13.0
		var p := Vector3(C.x + cos(a) * 13.0, 0.0, C.y + sin(a) * 13.0)
		if v.VarethArt.has("vk_colossus") and cos(a) * -0.6 + sin(a) * -0.8 > 0.35:
			continue   # the pool under the great arches (civilisation.gd)
		p.y = v.terrain.height_at(p.x, p.z)
		var s := 1.4 + fposmod(float(i) * 0.37, 0.6)
		var body: MeshInstance3D = k.cyl(self, 1.0 * s, 1.25 * s, 1.1, p + Vector3(0, 0.45, 0), v.m("v_bark"), true, 12)
		# Region pass 5: a scanned mossy stump with root flare in place of the 12-sided cylinder
		# (the cylinder stays as the collider; the clean cut face still sits on top).
		if not OS.get_cmdline_user_args().has("--no-region-kit") and ResourceLoader.exists(v.MEGA + "mossy_stump.glb"):
			body.visible = false
			var st: Node3D = v.mega(self, "mossy_stump", p - Vector3(0, 0.12, 0), float(i) * 47.0, 1.0)
			if st != null:
				st.scale = Vector3(1.25 * s, 1.3, 1.75 * s)
		var face: MeshInstance3D = k.cyl(self, 0.95 * s, 0.95 * s, 0.05, p + Vector3(0, 1.02, 0), v.m("v_scar"), false, 12)   # clean cut faces
		face.visible = body.visible
	k.light(self, Vector3(C.x, cy + 6.0, C.y), Color("#e8e0c8"), 0.6, 18.0)

func _shrine() -> void:
	var c := Vector3(C.x, cy, C.y)
	k.cyl(self, 4.2, 4.4, 0.8, c + Vector3(0, 0.2, 0), v.m("civic"), true, 20)
	k.cyl(self, 3.4, 3.4, 0.2, c + Vector3(0, 0.62, 0), v.m("slate"), false, 20)
	spring_water = v.water_plane(self, c + Vector3(0, 0.72, 0), Vector2(6.4, 6.4), Vector2.ZERO, 0.0)
	var disc := CylinderMesh.new()     # the basin is round: a square sheet stuck out at the corners
	disc.top_radius = 3.4
	disc.bottom_radius = 3.4
	disc.height = 0.02
	disc.radial_segments = 32
	spring_water.mesh = disc
	if load("res://scripts/world/hero_set.gd").on():   # a carved way-stone, out of the moon gate's line
		load("res://scripts/world/region_landmarks.gd").put(self, "rl_marker", c + Vector3(1.6, -0.1, -5.2), 180.0, Vector3.ONE * 1.2, "vareth")
		k.collider(self, Vector3(1.3, 3.0, 0.8), c + Vector3(1.6, 1.5, -5.2))
	else:
		v.arch(self, "crown_sigil", c + Vector3(0, 3.6, -4.8), 0.0, 0.9, "")
		k.box(self, Vector3(1.0, 3.0, 0.6), c + Vector3(0, 1.5, -4.8), v.m("slate"))
	# The living root road: two great roots crossing the basin east-west, pale and pulsing.
	for zo in [-1.2, 1.2]:
		var holder := Node3D.new()
		holder.position = c + Vector3(0.0, 0.6, zo)
		add_child(holder)
		var road: Node3D = v.root(holder, "bridge", Vector3.ZERO, 0.0, 1.2)
		if road != null and v.VarethArt.has("vk_colossus"):
			road.scale *= Vector3(0.95, 0.5, 0.55)   # low enough to see the falls over
		var glow := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.12
		cm.height = 8.0
		glow.mesh = cm
		glow.material_override = v.m("v_pollen")
		glow.rotation_degrees.z = 90.0
		glow.position = Vector3(0, 0.7, 0)
		holder.add_child(glow)
		live_roots.append(holder)
		var idx := live_roots.size()
		r.interact(self, c + Vector3(-3.0, 0.0, zo * 2.6), "Cut", "the pale root (" + ["north", "south"][idx - 1] + ")", func(gm):
			GameState.set_flag("vareth.shrine.cut_road")
			gm.show_toast("The root parts under Varynth with a sound like a held breath let go. All round the grove, the roots go still.", Color("#d8b0ff"), 5.0)
			GameState.add_corruption(4.0)
			refresh(), {"id": "v_grove:live_" + str(idx), "color": Color("#e8f0c8"),
				"condition": func() -> bool: return GameState.has_flag("vareth.shrine.read") and not GameState.has_flag("vareth.shrine.cleared") and not GameState.has_flag("vareth.shrine.cut_road"),
				"blocked": "A pale root crossing the basin. Read the shrine before you cut anything here."})
	# Dead growth: grey, brittle tangles choking the spring outlet on the west and south.
	for dp in [Vector3(2.4, 0.6, 2.0), Vector3(2.6, 0.6, -2.2)]:
		var holder := Node3D.new()
		holder.position = c + dp
		add_child(holder)
		v.root(holder, "tangle", Vector3.ZERO, dp.z * 30.0, 0.9)
		k.sphere(holder, 0.5, Vector3(0, 0.6, 0), k.flat(Color("#5a5650"), 1.0))
		dead_roots.append(holder)
		var di := dead_roots.size()
		r.interact(self, c + dp + Vector3(1.2, -0.6, 0.0), "Clear", "the dead growth (" + ["south", "north"][di - 1] + ")", func(gm):
			GameState.set_flag("vareth.shrine.dead_" + str(di))
			gm.show_toast("Grey wood crumbles away from the outlet.", Color("#e8dcc8"))
			if GameState.has_flag("vareth.shrine.dead_1") and GameState.has_flag("vareth.shrine.dead_2") and not GameState.has_flag("vareth.shrine.cut_road"):
				GameState.set_flag("vareth.shrine.cleared")
				gm.show_toast("The spring rises clear through the basin, round the living roots and out to the west. The road is whole.", Color("#a8e0ff"), 5.0)
				if gm.has_method("grant_xp"):
					gm.grant_xp(50, "Roots Around the Shrine")
			refresh(), {"id": "v_grove:dead_" + str(di), "consumed_flag": "vareth.shrine.dead_" + str(di), "color": Color("#c8c0b0"),
				"condition": func() -> bool: return GameState.has_flag("vareth.shrine.read"),
				"blocked": "Grey, brittle growth. Read the shrine first: which roots are the road?"})
	r.interact(self, c + Vector3(0.0, 0.0, -3.6), "Read", "the shrine", func(gm):
		gm.show_record("v_shrine")
		GameState.set_flag("vareth.shrine.read")
		gm.show_toast("Two roots run straight across like a road, pale and warm. Two more are grey and dry, wound round the outlet. Only the dead wood is choking the spring.", Color("#e8f0c8"), 6.0), {"id": "v_grove:shrine", "color": Color("#d8c8a8")})

func _hidden_stump() -> void:
	# One stump outside the ring is hollow; a root ladder drops into a small chamber below.
	var p := Vector3(C.x - 20.0, 0.0, C.y + 11.0)
	p.y = v.terrain.height_at(p.x, p.z)
	k.cyl(self, 1.6, 1.9, 1.6, p + Vector3(0, 0.7, 0), v.m("v_bark"), false, 12)
	k.cyl(self, 1.2, 1.2, 0.1, p + Vector3(0, 1.45, 0), k.flat(Color("#120e0a"), 1.0), false, 12)
	var below := p + Vector3(0, -6.0, 0)
	k.room(self, below, Vector3(5.0, 3.4, 5.0), v.m("wet_stone"), v.m("paving"), [], true)
	r.ladder(self, below + Vector3(0, 0, 1.4), p + Vector3(0, 1.4, 0.6), Vector3(0, 0, -1), "the hollow stump")
	k.sword_in_ground(self, below + Vector3(-1.6, 0.0, -1.6), 40.0, 15.0)
	v.cache(self, below + Vector3(1.4, 0.0, -1.2), 200.0, "v_grove_stump", {"material.root_resin": 2, "consumable.ember_draught": 1}, 80, "a defender's cache")
	k.light(self, below + Vector3(0, 2.6, 0), Color("#ffd8a0"), 0.6, 6.0)

func refresh() -> void:
	var cut := GameState.has_flag("vareth.shrine.cut_road")
	for i in range(dead_roots.size()):
		(dead_roots[i] as Node3D).visible = not GameState.has_flag("vareth.shrine.dead_" + str(i + 1))
	for lr in live_roots:
		for c in (lr as Node3D).get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = not cut
	if cut and live_roots.size() > 0:
		(live_roots[0] as Node3D).rotation_degrees.z = 12.0
	if spring_water != null:
		spring_water.position.y = cy + (0.95 if (GameState.has_flag("vareth.shrine.cleared") or cut) else 0.72)

func tick(_delta: float) -> void:
	pass
