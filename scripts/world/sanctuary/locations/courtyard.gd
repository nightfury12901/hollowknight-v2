extends Node3D
## The Ruined Courtyard: the existing hall and Sentinel arena (built by the base game), plus the
## ruined perimeter, four road gates, the Seven-Blade monument and its beacon, and the lift that
## (once released from below) links the monument to the Guardian's Sanctum.

const LIFT_TOP := Vector3(0.0, 0.0, 23.0)
const LIFT_BOTTOM := Vector3(10.0, -24.0, 12.0)

const RegionScript := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const KitScript := preload("res://scripts/world/sanctuary/kit.gd")
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")
const RegionDress := preload("res://scripts/world/sanctuary/region_dress.gd")

const Hero := preload("res://scripts/world/hero_set.gd")
const CourtyardArt := preload("res://scripts/world/sanctuary/courtyard_art.gd")

var r: RegionScript
var k: KitScript
var g

func build() -> void:
	r.add_zone("The Ruined Courtyard", Vector3(-34, -6, -34), Vector3(34, 30, 34), "zone.courtyard.visited")
	_build_perimeter()
	_build_monument()
	_build_details()
	_build_oath_statues()
	if CourtyardArt.on():
		var art := CourtyardArt.new()
		add_child(art)
		art.build(k)

## Four oath-statues ring the Sentinel's ground. In the fight they block its hurled blades (two
## each, then they topple outward) and the halo-tear shockwave fells two. Once the Sentinel is
## defeated they lie where they fell.
func _build_oath_statues() -> void:
	var c := Vector3(1.0, 0.0, -3.0)
	var down := GameState.has_flag("boss.sentinel.defeated")
	for a_deg in [-160.0, -115.0, -65.0, -20.0]:
		var a := deg_to_rad(a_deg)
		var out := Vector3(cos(a), 0.0, sin(a))
		var base := c + out * 11.5      # was 9.5: they stood in the way of a man stepping back
		base.y = k.gy(base.x, base.z)
		var pivot := Node3D.new()
		pivot.position = base + out * 0.8
		pivot.rotation.y = atan2(out.x, out.z)
		add_child(pivot)
		pivot.add_to_group("sentinel_arena_statue")
		pivot.set_meta("hp", 2)
		pivot.set_meta("down", down)
		if CourtyardArt.on():
			CourtyardArt.knight(k, pivot, Vector3(0.0, 0.3, -0.8), 0.0, 0.6, false, false)
			k.box(pivot, Vector3(1.75, 0.36, 1.65), Vector3(0.0, 0.17, -0.8), CourtyardArt.mat("hc_plain"), false)
		else:
			k.statue(pivot, Vector3(0.0, 0.0, -0.8), 180.0, "lowered", k.m("granite_pale"), 1.35, false, true)
		k.collider(pivot, Vector3(1.6, 4.2, 1.6), Vector3(0.0, 2.1, -0.8))
		if down:
			pivot.rotation_degrees.x = 84.0

func _build_perimeter() -> void:
	var wall_mat: Material = k.m("granite")
	var s := 34.0
	# [from, to] along each side; the gaps are the four roads and collapses.
	var runs := [
		[Vector3(-s, 0, -s), Vector3(-7, 0, -s)], [Vector3(7, 0, -s), Vector3(s, 0, -s)],
		[Vector3(-s, 0, -s), Vector3(-s, 0, -8)], [Vector3(-s, 0, 5), Vector3(-s, 0, 18)], [Vector3(-s, 0, 23), Vector3(-s, 0, s)],
		[Vector3(-s, 0, s), Vector3(-6, 0, s)], [Vector3(6, 0, s), Vector3(s, 0, s)],
		[Vector3(s, 0, -s), Vector3(s, 0, -10)], [Vector3(s, 0, 3), Vector3(s, 0, 12)], [Vector3(s, 0, 19), Vector3(s, 0, s)],
	]
	var i := 0
	for run in runs:
		var before := get_child_count()
		k.wall(self, run[0], run[1], 4.2 + float(i % 3) * 0.6, 1.2, wall_mat, 1.6, 100 + i, i % 2 == 0)
		if RegionDress.on():
			# Region pass: curtain modules (buttresses, crenels, breaches, snow) over the colliders.
			RegionDress.hide_new(self, before)
			var mid: Vector3 = (Vector3(run[0]) + Vector3(run[1])) * 0.5
			RegionDress.curtain_run(self, run[0], run[1], 4.2 + float(i % 3) * 0.6, Vector3(mid.x, 0.0, mid.z), func(x, z): return k.gy(x, z), 100 + i)
		i += 1
	# Corner towers, all broken.
	for cx in [-s, s]:
		for cz in [-s, s]:
			var c := k.seat(Vector3(cx, 0, cz), -0.4)
			var body := k.box(self, Vector3(5.0, 7.5, 5.0), c + Vector3(0.0, 3.75, 0.0), k.m("granite_dark"))
			var cap := k.box(self, Vector3(5.6, 0.6, 5.6), c + Vector3(0.0, 7.6, 0.0), k.m("granite"), false)
			# Region kit: Order towers (two ruined, two still crenellated), the box stays as collider.
			var tk := "sr_tower_5x8b" if cx * cz > 0.0 else "sr_tower_5x8c"
			if Monuments.SR(tk):
				body.visible = false
				cap.visible = false
				Monuments.place(self, tk, c, 180.0 if cz < 0.0 else 0.0, 1.0)
			k.rubble(self, c + Vector3(signf(cx) * -3.5, 0.0, signf(cz) * -3.5), 2.5, 6, k.m("rubble"), int(cx + cz) + 300)
	# Gate arches on the four roads, each with a sign naming where the road leads.
	var gates := [
		[Vector3(0, 0, -s), 0.0, "THE NORTH ROAD", 180.0],
		[Vector3(-s, 0, -1.5), 90.0, "WEST: THE WOODS AND THE GORGE", -90.0],
		[Vector3(0, 0, s), 0.0, "SOUTH: THE ARCHIVE", 0.0],
		[Vector3(s, 0, -3.5), 90.0, "EAST: THE HOSPICE", 90.0],
	]
	for gt in gates:
		var p := k.seat(gt[0], -0.2)
		if gt[2] == "THE NORTH ROAD" and Monuments.place(self, "portal", p, 0.0, 1.35) != null:
			# The north road enters through the great portal: the courtyard's front door.
			var cut: bool = CourtyardArt.Cut.on()
			k.inscription(self, p + (Vector3(0.0, 16.0, -2.95) if cut else Vector3(0.0, 15.4, -2.45)), 180.0, "THE NORTH ROAD", Vector2(5.0, 0.8), 70, Color("#2c261e"), k.m("granite_pale"), 0.25)
			for side in [-1.0, 1.0]:
				k.light(self, p + Vector3(side * 7.6, 5.0, -3.6), Color("#3ad8c8"), 0.8, 7.0)
				k.light(self, p + Vector3(side * 7.6, 5.0, 3.6), Color("#ffc070"), 0.7, 7.0)
			continue
		var inward: Vector3 = -Vector3(gt[0]).normalized()
		var read := 90.0 if inward.x > 0.5 else -90.0 if inward.x < -0.5 else 180.0      # read from the courtyard; it was cut mirrored
		if Monuments.SR("sr_road_gate"):
			# Region kit: a blade-arch gate with an attic; the road's name is cut in its panel.
			CourtyardArt.repaint(Monuments.place(self, "sr_road_gate", p, gt[1], 1.0))
			var along := Vector3(1, 0, 0) if is_zero_approx(float(gt[1])) else Vector3(0, 0, 1)
			for sx in [-1.0, 1.0]:
				var sz := Vector3(1.7, 6.0, 1.7)
				k.collider(self, sz, p + along * (sx * 4.8) + Vector3(0.0, 3.0, 0.0))
			k.sign_text(self, p + Vector3(0.0, 8.65, 0.0) + inward * 0.9, read, gt[2], 40)
			continue
		k.arch(self, p, gt[1], 8.0, 6.0, 1.6, k.m("granite_pale"), 1.4)
		k.sign_text(self, p + Vector3(0.0, 7.6, 0.0) + inward * 0.9, read, gt[2], 40)
		k.banner(self, p + Vector3(0.0, 6.0, 0.0) + inward * 0.85, gt[1], 3.0, 1.6, k.m("cloth_red"))
	# Collapsed breaches with rubble spill.
	k.rubble(self, Vector3(-s, 0, 20.5), 3.2, 12, k.m("rubble"), 7)
	k.rubble(self, Vector3(s, 0, 15.5), 3.2, 12, k.m("rubble"), 8)

func _build_monument() -> void:
	var c := Vector3(0.0, 0.0, 14.0)
	# The Monument of the Seven: three tiers, the carved relief band, the stele with the Order's
	# mark, six blades and the empty seventh socket (the mural's vacant place), on the old footing.
	var mon := Monuments.place(self, "seven_monument", c, 180.0, 1.0)   # outer tier stops short of the lift plinth at z 21.3
	CourtyardArt.repaint(mon)
	if mon != null and mon.has_node("MonumentCollision"):
		# Solid under the overhanging lip: a hit from the Sentinel could shove Kael beneath it and jam him.
		Monuments._cyl(mon.get_node("MonumentCollision"), 5.0, 1.95, Vector3(0.0, 0.975, 0.0))
	if mon == null:
		k.cyl(self, 6.8, 7.2, 0.5, c + Vector3(0.0, 0.25, 0.0), k.m("paving"), true, 14)
		k.box(self, Vector3(1.2, 13.0, 1.2), c + Vector3(0.0, 8.7, 0.0), k.m("granite_pale"))
	# The beacon still burns in the broken crown above the stele.
	if Hero.on():
		Hero.courtyard(k, self, c)
	elif CourtyardArt.on():
		CourtyardArt.piece(self, "hc_armillary", c + Vector3(0.0, 12.6, 0.0))
	else:
		k.sphere(self, 0.55, c + Vector3(0.0, 12.0, 0.0), k.m("glow_gold"))
	k.light(self, c + Vector3(0.0, 12.0, 0.0), Color("#ffd27a"), 1.6, 26.0)
	k.light(self, c + Vector3(0.0, 4.0, -7.5), Color("#ffe0b0"), 0.7, 10.0)
	# Rubble from the broken arc of the outer ring (north-west, where the Sentinel struck it).
	k.rubble(self, c + Vector3(-5.2, 0.0, -4.6), 2.2, 8, k.m("rubble"), 61)
	k.inscription(self, c + Vector3(0.0, 1.8, -4.45), 180.0, "THE SEVEN STOOD HERE", Vector2(5.4, 0.7), 70)
	r.record(self, c + Vector3(0.0, 0.0, -7.6), "courtyard_inscription", "plaque", 180.0, "Read")
	# Four founders on pedestals on the south side, turned toward the monument (the north half
	# stays open: it is the Sentinel's ground).
	for a_deg in [25.0, 62.0, 118.0, 155.0]:
		var a := deg_to_rad(a_deg)
		var p := k.seat(c + Vector3(cos(a) * 12.5, 0.0, sin(a) * 12.5), -0.2)
		var to_c := (c - p).normalized()
		var yaw := rad_to_deg(atan2(-to_c.x, -to_c.z))
		if CourtyardArt.on():
			CourtyardArt.knight(k, self, p, yaw, 0.6)
			continue
		Monuments.place(self, "pedestal", p, yaw, 0.8)
		var pose := "founder_salute" if int(a_deg) % 2 == 0 else "founder_planted"
		if Monuments.place(self, pose, p + Vector3(0.0, 1.56, 0.0), yaw, 0.62) == null:
			k.statue(self, p, yaw, "raised", k.m("granite_pale"), 1.4)
	# One founder lies where it fell, its sword snapped beside it.
	var fallen := Monuments.place(self, "founder_planted", k.seat(Vector3(-17.5, 0.0, 6.0), -0.6), 0.0, 0.6)
	if fallen != null:
		fallen.rotation_degrees = Vector3(-84.0, -60.0, 0.0)
	k.sword_in_ground(self, k.seat(Vector3(-14.5, 0.0, 9.0)), 40.0, 25.0)
	_build_lift()

func _build_lift() -> void:
	var p := LIFT_TOP
	k.box(self, Vector3(3.4, 0.3, 3.4), p + Vector3(0.0, 0.15, 0.0), k.m("bronze"), true)
	k.box(self, Vector3(2.8, 0.08, 2.8), p + Vector3(0.0, 0.34, 0.0), k.m("granite_dark"), false)
	var art: Script = load("res://scripts/world/interior_art.gd")
	var stone: Material = art.mat("ik_stone", "sanctuary") if CourtyardArt.on() else k.m("iron")
	var bronze: Material = art.mat("ik_bronze", "sanctuary") if CourtyardArt.on() else k.m("iron")
	for sx in [-1.0, 1.0]:
		k.box(self, Vector3(0.42, 3.2, 0.42), p + Vector3(sx * 1.6, 1.6, -1.6), stone)
		k.box(self, Vector3(0.62, 0.35, 0.62), p + Vector3(sx * 1.6, 0.18, -1.6), stone, false)
		k.box(self, Vector3(0.58, 0.18, 0.58), p + Vector3(sx * 1.6, 3.02, -1.6), stone, false)
	k.box(self, Vector3(3.9, 0.34, 0.36), p + Vector3(0.0, 3.28, -1.6), bronze, false)
	if CourtyardArt.on():   # the hoist wheel and its chains
		k.cyl(self, 0.42, 0.42, 0.16, p + Vector3(0.0, 2.8, -1.6), bronze, false, 16, Vector3(90, 0, 0))
		for cx in [-0.4, 0.4]:
			k.cyl(self, 0.03, 0.03, 2.5, p + Vector3(cx, 1.6, -1.6), bronze, false, 6)
	r.interact(self, p + Vector3(0.0, 0.3, 0.0), "Ride", "the lift down to the Sanctum", func(gm):
		gm.play_rumble()
		gm.fade_transition(func():
			gm._place_player(LIFT_BOTTOM + Vector3(0.0, 1.1, 0.0), 0.0)
			gm.show_toast("The lift sinks through the dark to the Guardian's Sanctum.")), {
		"id": "lift:courtyard_top",
		"condition": func() -> bool: return GameState.has_flag("shortcut.courtyard_lift.open"),
		"blocked": "The lift plinth is locked from below.",
		"radius": 2.2})

func _build_details() -> void:
	r.waystone(self, k.seat(Vector3(-7.5, 0.0, -9.0)), 180.0, "The Ruined Courtyard")
	# The Sentinel's empty plinth: it stepped down from here and never went back.
	var sp := k.seat(Vector3(9.0, 0.0, -8.0))
	var pl := k.box(self, Vector3(2.6, 1.2, 2.6), sp + Vector3(0.0, 0.6, 0.0), k.m("granite_pale"))
	if CourtyardArt.on():
		pl.visible = false
		CourtyardArt.piece(self, "hc_plinth", sp, 0.0, 0.56)
	else:
		k.box(self, Vector3(1.0, 0.25, 1.2), sp + Vector3(-0.5, 1.32, 0.0), k.m("granite_dark"), false)
	r.record(self, sp + Vector3(0.0, 0.0, 2.0), "sentinel_plinth", "plaque", 0.0)
	for p in [Vector3(-12, 0, 6), Vector3(13, 0, 8), Vector3(-16, 0, -26), Vector3(17, 0, -27), Vector3(-24, 0, 24), Vector3(25, 0, 24)]:
		if not CourtyardArt.on():
			k.brazier(self, k.seat(p), true, false, 0.9)
	if not CourtyardArt.on():
		_build_colonnades()
		_build_relief_screen()
	_build_murals()
	_build_storytelling()
	k.rubble(self, Vector3(14, 0, 18), 3.0, 8, k.m("rubble"), 31)
	k.rubble(self, Vector3(-18, 0, -4), 2.5, 7, k.m("rubble"), 32)

func on_encounter_defeated(id: String) -> void:
	if id == "sentinel" and not GameState.has_item("sigil.gatewarden"):
		r.give("sigil.gatewarden")
		g.show_toast("The Sentinel's halo cools into a seal of the Order. The inner gates will answer it.", Color("#ffd27a"), 6.0)
		g.set_checkpoint(g.player.global_position, g.player.rotation.y, "The Ruined Courtyard")

## East and west colonnades: Order pillars (three variants, scaled to 0.62 = 8.7 m) with arches
## between some of them; several fallen. They frame the courtyard without entering the arena.
func _build_colonnades() -> void:
	var kinds := ["pillar_a", "pillar_b", "pillar_c", "pillar_a", "pillar_c", "pillar_b"]
	for side in [-1.0, 1.0]:
		var x: float = side * 26.5
		var zs := [-22.0, -12.0, 0.0, 10.0, 20.0, 28.0]
		for i in range(zs.size()):
			var z: float = zs[i]
			if absf(z - (-1.5 if side < 0.0 else -3.5)) < 5.0:
				continue   # leave the east / west roads open
			var kind: String = kinds[(i + (1 if side > 0.0 else 0)) % kinds.size()]
			var p := k.seat(Vector3(x, 0.0, z), -0.3)
			if Monuments.place(self, kind, p, 90.0 * side + (i * 7.0), 0.62) == null:
				k.pillar(self, p, 7.0, 0.5, k.m("granite"), true)
			var nxt: String = kinds[(i + 1 + (1 if side > 0.0 else 0)) % kinds.size()]
			if kind != "pillar_c" and i + 1 < zs.size() and nxt != "pillar_c" and absf(zs[i + 1] - z) < 11.0:
				var dz: float = zs[i + 1] - z
				var arch := Monuments.place(self, "arch_span", p + Vector3(0.0, 8.75, dz * 0.5), 90.0, 0.62)
				if arch != null:
					arch.scale = Vector3(dz / 8.0, 0.62, 0.62)   # span the actual pillar spacing
			if kind == "pillar_c":
				var cap := Monuments.place(self, "capital_fallen", k.seat(Vector3(x - side * 2.6, 0.0, z + 1.5), -0.2), i * 40.0, 0.62)
				if cap != null:
					cap.rotation_degrees.x = 18.0

## The Seven Blades relief: a carved screen over the south gate, seen behind the monument from the
## north road. Seven tall blades in bronze, the seventh dark.
func _build_relief_screen() -> void:
	var z := 33.2
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(6.0, 12.0, 1.6), Vector3(side * 7.0, 6.0, z), k.m("granite_pale"))
		k.box(self, Vector3(6.6, 0.6, 2.0), Vector3(side * 7.0, 0.3, z), k.m("granite_dark"))
	k.box(self, Vector3(20.0, 4.6, 1.6), Vector3(0.0, 9.7, z), k.m("granite_pale"))
	k.box(self, Vector3(20.8, 0.7, 2.0), Vector3(0.0, 12.3, z), k.m("granite_dark"), false)
	k.box(self, Vector3(18.4, 3.6, 0.3), Vector3(0.0, 9.7, z - 0.85), k.m("granite_dark"), false)
	for i in range(7):
		var x := -7.8 + i * 2.6
		var mat: Material = k.m("bronze_lit") if i < 6 else k.m("black")
		k.box(self, Vector3(0.32, 2.6, 0.25), Vector3(x, 9.9, z - 1.05), mat, false)
		k.box(self, Vector3(1.1, 0.22, 0.25), Vector3(x, 8.75, z - 1.05), mat, false)
		k.box(self, Vector3(0.2, 0.4, 0.25), Vector3(x, 8.45, z - 1.05), mat, false)
	for side in [-1.0, 1.0]:
		k.inscription(self, Vector3(side * 7.0, 4.2, z - 0.85), 180.0, "SEVEN STOOD" if side < 0.0 else "SEVEN KEPT", Vector2(4.4, 0.7), 64)
	k.light(self, Vector3(0.0, 7.0, z - 4.0), Color("#ffd8a0"), 0.8, 12.0)

## The fall of the Order, told in objects: broken weapons, a torn banner, an overturned offering
## brazier, scattered ceremonial bowls, and the Sentinel's gouges and violet scorch around its plinth.
func _build_storytelling() -> void:
	for sw in [[Vector3(-18, 0, -6), 30.0, 20.0], [Vector3(-16.5, 0, -8), -50.0, 35.0], [Vector3(18, 0, 6), 70.0, 15.0], [Vector3(5, 0, -26), 10.0, 30.0]]:
		k.sword_in_ground(self, k.seat(sw[0]), float(sw[1]), float(sw[2]))
	# Torn banners on the north gate and a fallen one across the paving.
	# A standard: the banner hangs from a crossbar on an iron pole set in a stone socket (it used
	# to hang from nothing).
	var sb := k.seat(Vector3(-12.0, 0.0, -30.0))
	k.cyl(self, 0.32, 0.4, 0.5, sb + Vector3(0.0, 0.25, -0.12), k.m("granite_dark"), true, 8)
	k.cyl(self, 0.06, 0.07, 6.7, sb + Vector3(0.0, 3.35, -0.12), k.m("iron"), true, 8)
	k.sphere(self, 0.12, sb + Vector3(0.0, 6.8, -0.12), k.m("bronze"))
	k.banner(self, sb + Vector3(0, 6.0, 0), 0.0, 2.2, 1.4, k.m("cloth_red"))
	if not CourtyardArt.on():
		k.box(self, Vector3(1.4, 0.04, 3.6), k.seat(Vector3(-10.0, 0.0, -24.0), 0.04), k.m("cloth_red"), false, Vector3(0, 25, 0))
	# Overturned brazier and spilled bowls of the last rite.
	k.cyl(self, 0.5, 0.3, 0.7, k.seat(Vector3(6.0, 0.0, 22.5), 0.35), k.m("bronze"), false, 10, Vector3(0, 0, 80))
	for i in range(5):
		var a := float(i) * 1.3
		k.cyl(self, 0.28, 0.2, 0.14, k.seat(Vector3(7.5 + cos(a) * 1.4, 0.0, 23.5 + sin(a) * 1.2), 0.07), k.m("bronze"), false, 8, Vector3(0, 0, 30 * i))
	# The Sentinel's path: gouges and violet scorch from its plinth toward the monument.
	# Soft ragged scorch decals (flat boxes read as a blocky road).
	var sp := Vector3(9.0, 0.0, -8.0)
	var scorch_sh := load("res://assets/shaders/fx_scorch.gdshader") as Shader
	for i in range(6):
		var t := float(i) / 5.0
		var p := sp.lerp(Vector3(2.0, 0.0, 6.0), t)
		for j in range(2 if i % 2 == 0 else 1):
			var sm := ShaderMaterial.new()
			sm.shader = scorch_sh
			sm.set_shader_parameter("mark_color", Color(0.05, 0.02, 0.07))
			sm.set_shader_parameter("ember_color", Color(0.55, 0.25, 0.85))
			sm.set_shader_parameter("ember", 0.25 if j == 0 else 0.6)
			sm.set_shader_parameter("alpha", 0.8 if j == 0 else 0.55)
			sm.set_shader_parameter("seed", float(i * 7 + j * 3))
			sm.set_shader_parameter("cracks", 4.0)
			sm.render_priority = -2
			var pm := PlaneMesh.new()
			pm.size = Vector2(1.1, 3.0) if j == 0 else Vector2(2.2, 1.8)
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = sm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = k.seat(p + (Vector3.ZERO if j == 0 else Vector3(0.8, 0, 0.4)), 0.03)
			mi.rotation_degrees.y = (-27.0 + i * 6.0) if j == 0 else float(i * 40)
			add_child(mi)
	# Snow gathered against the walls and in the lee of the monument.
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in range(16):
		var side: int = rng.randi() % 4
		var t := rng.randf_range(-30.0, 30.0)
		var p := [Vector3(t, 0, -32.5), Vector3(t, 0, 32.0), Vector3(-32.5, 0, t), Vector3(32.5, 0, t)][side] as Vector3
		k.snow_drift(self, k.seat(p, -0.3), Vector3(rng.randf_range(1.8, 3.4), rng.randf_range(0.6, 1.0), rng.randf_range(1.2, 2.0)), rng.randf() * 360.0)
	k.mist_sheet(self, Vector3(0.0, 0.5, 0.0), Vector2(64.0, 64.0), 0.045)

## Carved murals on the inner faces of the east and west walls: the six founders and the vacant
## seventh place, lit from below. Order steles with rune bands flank the monument's approach.
func _build_murals() -> void:
	for m in [[Vector3(-33.0, 0, -20.0), -90.0], [Vector3(33.0, 0, -22.0), 90.0], [Vector3(-21.0, 0, 33.0), 0.0], [Vector3(33.0, 0, 26.5), 90.0]]:
		var p := k.seat(m[0], -0.1)
		if Monuments.place(self, "relief", p, m[1], 1.0) != null:
			var inward := Vector3(-signf(p.x), 0.0, 0.0) if absf(p.x) > 30.0 else Vector3(0.0, 0.0, -1.0)
			k.light(self, p + inward * 2.2 + Vector3(0.0, 0.8, 0.0), Color("#ffc890"), 0.6, 6.0)
	for side in ([] if Hero.on() else [-1.0, 1.0]):
		var sp := k.seat(Vector3(float(side) * 5.2, 0.0, 3.2), -0.1)
		var st := Monuments.place(self, "stele", sp, 180.0, 1.0)
		CourtyardArt.repaint(st)
		if st != null:
			Monuments.set_runes(st, true)
			k.light(self, sp + Vector3(0.0, 4.0, -0.8), Color("#3ad8c8"), 0.5, 5.0)
