extends Node3D
## The Eternal Icefields (sheet panel 3): the lake, ruins on its banks, a village the winter kept, a battle that stopped, thin ice.

const Memory := preload("res://scripts/world/far/memory.gd")
var r
var k
var g
var a
## Ice that will not hold him: x, z, radius. It is darker than the rest, and it creaks first.
const THIN := [[33.0, 186.0, 8.5], [-34.0, 216.0, 6.0], [38.0, 222.0, 6.5], [-60.0, 226.0, 5.5]]
var hearth: OmniLight3D
var door
var table
var folks: Array = []
var _ready_ := false
var _was := false
var _on := 0.0
var _last := -1

func build() -> void:
	r.waystone(self, r.at(14, 20, 176), 200.0, "The Frozen Lake")
	# ruins of the banks: what stood here before the water did
	for e in [["ruin_arch", -44, 164, 30, 1.2], ["ruin_arch", 46, 166, 150, 1.3], ["tower_f", -56, 164, 0, 0.8], ["tower_d", 58, 160, 30, 0.8], ["tower_b", 98, 176, 10, 0.8], ["tower_h", 104, 206, 0, 0.9], ["ruin_arch", 90, 212, 70, 1.1],
			["tower_d", -112, 200, 0, 0.9], ["ruin_arch", -106, 212, 100, 1.2], ["wall_b", -50, 248, 0, 0.8], ["wall_b", 40, 250, 180, 0.9], ["tower_f", 60, 250, 0, 0.9], ["tower_e", 24, 247, 0, 0.9], ["tower_e", -20, 248, 0, 0.9]]:
		a.piece(self, e[0], r.on(e[1], e[2], -1.6), e[3], {"s": e[4], "vis": 900.0})
	# the island, with the bell-tower's foot on it
	for i in 4:
		var t := TAU * i / 4 + 0.4
		a.piece(self, "column", r.on(4 + cos(t) * 5.4, 200 + sin(t) * 5.4, -0.2), 0.0, {"s": Vector3(0.9, [1.0, 0.5, 0.8, 0.3][i], 0.9)})
	a.piece(self, "hooded", r.on(4, 200.6), 0.0, {"s": 1.25})
	r.record(self, r.on(2.4, 195.6), "f_isle", "stone", 0.0)
	# old ice standing in the banks, blue where it is thick
	for e in [[-70, 172, 1.0], [-92, 170, 1.4], [70, 172, 1.2], [-104, 222, 1.5], [104, 226, 1.3], [-62, 240, 1.1], [64, 240, 1.2], [-32, 158, 0.9], [34, 158, 0.9]]:
		ice_crag(r.on(e[0], e[1], -4.0), e[0] * 5.0, e[2])
	for e in [[-24, 40.2, 156.5, 0.9], [28, 38.0, 157.5, 0.8], [-86, 46.0, 163.5, 1.3], [84, 47.0, 166.0, 1.3], [-46, 38.0, 249.0, 0.9], [50, 38.0, 250.0, 1.0]]:
		a.piece(self, "icefall_1", r.at(e[0], e[1], e[2]), 180.0 if e[2] < 200 else 0.0, {"s": Vector3(e[3] * 1.6, e[3] * 2.0, e[3]), "solid": false, "vis": 500.0})
	_forest()
	_battle()
	_village()
	for e in THIN:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.004, 0.02, 0.032)
		m.roughness = 0.06
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.gradient = Gradient.new()
		gt.gradient.set_color(0, Color(1, 1, 1, 0.93))
		gt.gradient.set_color(1, Color(1, 1, 1, 0.0))
		gt.gradient.add_point(0.72, Color(1, 1, 1, 0.80))
		m.albedo_texture = gt
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * e[2] * 2.3
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = m
		mi.position = r.at(e[0], 20.05, e[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for i in 5:
		k.mist_sheet(self, r.at(-80 + i * 40, 22.0, 206 + 18 * (i % 2)), Vector2(46, 30), 0.10, Color("#a4c0d8"))
	# --- the way in under the mountain
	for s in [-1.0, 1.0]:
		ice_crag(r.on(-103 + s * 9.0, 236, -3.0), 40.0 * s, 0.9)
		a.piece(self, "crystal_0", r.on(-108 + s * 6.5, 246), 60.0 * s, {"s": 1.2, "vis": 260.0})
	a.piece(self, "crystal_1", r.on(-100, 243), 20.0, {"s": 1.0})
	a.light(self, r.on(-108, 246, 3.0), Color("#4aa8ff"), 2.4, 16.0, 120.0)
	r.record(self, r.on(-98.5, 231), "f_cave", "stone", 300.0)

func ice_crag(p: Vector3, yaw: float, s: float) -> void:
	var n0 := get_child_count()
	a.crag(self, p, yaw, Vector3.ONE * 0.34 * s)
	for i in range(n0, get_child_count()):
		if get_child(i) is MeshInstance3D:
			(get_child(i) as MeshInstance3D).material_override = a.m("ice")

func _forest() -> void:
	var path := "res://assets/megascans/sanctuary/dead_tree.glb"
	if not ResourceLoader.exists(path):
		return
	var root := (load(path) as PackedScene).instantiate()
	var mesh: Mesh = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if mesh == null or (n as MeshInstance3D).mesh.get_aabb().size.length() > mesh.get_aabb().size.length():
			mesh = (n as MeshInstance3D).mesh
	root.free()
	var hgt := maxf(mesh.get_aabb().size.y, 0.1)
	var rg := RandomNumberGenerator.new()
	rg.seed = 8
	var at := []
	for e in [[-50, 172, 16, 26], [84, 222, 14, 20], [-84, 226, 14, 18], [56, 174, 14, 16], [-150, 430, 24, 22]]:
		for i in int(e[3]):
			var x: float = e[0] + rg.randfn(0.0, e[2] * 0.6)
			var z: float = e[1] + rg.randfn(0.0, e[2] * 0.35)
			var y: float = r.on(x, z).y
			if e[0] == -150 and x > -174.0 and x < -146.0 or absf(r.on(x + 1, z).y - y) > 0.8 or absf(r.on(x, z + 1).y - y) > 0.8:
				continue
			at.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU) * Basis(Vector3.RIGHT, rg.randf_range(-0.12, 0.12)) * Basis.from_scale(Vector3.ONE * rg.randf_range(5.0, 11.0) / hgt), Vector3(x, y - 0.3, z + r.Z0)))
			k.collider(self, Vector3(0.6, 4, 0.6), Vector3(x, y + 2.0, z + r.Z0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = a.m("pane_fall")
	mi.set_meta("no_grain", true)
	add_child(mi)

func _battle() -> void:
	# The day it stopped: two lines that had just met.
	for e in [["hollowed_knight", 58, 186, 90, "Attack1", 0.6], ["oathbound_captain", 61, 186.4, 270, "Attack1", 0.5], ["hollowed_knight", 66, 190, 60, "Attack2", 0.7], ["hollowed_knight", 68.4, 191.4, 245, "Block", 0.4], ["hollowed_knight", 71, 185, 110, "Walk", 0.3],
			["oathbound_captain", 75, 194, 280, "Attack2", 0.6], ["hollowed_knight", 60, 197, 80, "Hit", 0.3], ["frostbound_archer", 78, 189, 270, "Attack1", 0.7]]:
		r.frozen(self, e[0], r.on(e[1], e[2]), e[3], e[4], e[5])
	for i in 12:
		k.sword_in_ground(self, r.on(54 + fmod(i * 7.7, 28.0), 182 + fmod(i * 5.3, 18.0)), i * 47.0, 14.0)
	for e in [[56, 183, 100], [79, 196, 250]]:
		a.slab(self, r.on(e[0], e[1], 5.4), Vector3(0.14, 5.6, 0.14), "ae_board", 0.0, false)
		a.flag(self, r.on(e[0], e[1], 5.2), e[2], 1.4, 3.0)
	r.record(self, r.on(80, 183), "f_battle", "stone", 90.0)
	# one who had sat down to write
	r.frozen(self, "ash_soldier", r.on(88, 196), 200, "Sit", 0.5)
	r.interact(self, r.on(88, 194.6), "Take", "the letter out of his glove", func(gm):
		GameState.add_item("quest.f_letter", 1)
		GameState.set_flag("letter.taken")
		Quests.evaluate()
		gm.show_toast("Dear Tam, it is not so cold as they said. When I come over the ridge I will", Color("#cfe4f4"), 8.0), {"id": "letter:take", "radius": 2.6, "color": Color("#ffd89a"), "condition": func(): return not GameState.has_flag("letter.taken")})

func _village() -> void:
	for e in [["house_a", -96, 184, 200, 1.0, -0.9], ["house_c", -84, 199, 20, 0.9, -1.4], ["house_a", -72, 176, 160, 0.95, -0.7], ["house_b", -98, 198, 300, 0.85, -2.2]]:
		a.piece(self, e[0], r.on(e[1], e[2], e[5]), e[3], {"s": e[4], "swap": {"ae_pane_lit": "fb_glass"}, "vis": 500.0})
	a.piece(self, "boat", r.on(-66, 200, 0.2), 70.0, {"tilt": Vector3(0, 0, 24)})
	a.debris(self, r.on(-90, 192), 6.0, 7, 5)
	_last_winter()
	r.record(self, r.on(-76.5, 184), "f_village", "note", 30.0)

## The Last Winter: a house on the shore whose people were going to leave in a week.
func _last_winter() -> void:
	var c: Vector3 = r.on(-84, 189, 0.45)
	a.room(self, c, Vector3(9.0, 3.8, 8.0), [{"side": "e", "center": 0.0, "width": 1.9, "height": 2.7}], "ae_ashlar", "ae_floor", true, 0.7)
	a.piece(self, "house_b", c + Vector3(0, 4.2, 0), 90.0, {"s": Vector3(1.05, 0.74, 1.15), "solid": false, "vis": 500.0, "swap": {"ae_pane_lit": "fb_glass"}})
	a.ramp(self, r.on(-76.4, 189, -0.1), c + Vector3(5.0, 0.0, 0), 2.4)
	a.block(self, c + Vector3(-4.0, 0, 0), Vector3(0.9, 2.6, 2.6), "ae_ashlar_dark")
	a.block(self, c + Vector3(-3.4, 0, 0), Vector3(0.7, 0.35, 1.8), "ae_ashlar_dark")
	hearth = a.light(self, c + Vector3(-2.9, 0.9, 0), Color("#ff9a48"), 0.0, 9.0, 60.0)
	a.light(self, c + Vector3(0.5, 2.9, 0), Color("#9fc4ea"), 1.0, 8.0, 50.0)
	for e in [["ae_keeper_b", -2.0, 0.7, 110, "Idle"], ["vh_weaver_b", -1.8, -1.0, 70, "Idle"], ["vh_wood_c", -0.8, -2.0, 60, "Idle"], ["ae_scholar_b", -0.6, 1.7, 120, "Idle"]]:
		folks.append(r.frozen(self, e[0], c + Vector3(e[1], 0, e[2]), e[3], e[4], 0.4))
	door = Memory.put(self, r, "winter_a", c + Vector3(5.2, 1.0, 1.35), {"mode": "keep", "reach": 7.0, "on_change": func(on): _told(on, "Bo, Bo, Bo, Inga, Bo. Heights, in chalk. The last is as high as a man's knee, and beside it: WHEN IT THAWS.")})
	for i in 5:
		a.slab(door.then, c + Vector3(4.93, 0.55 + 0.17 * i, 1.25), Vector3(0.03, 0.022, 0.34 - 0.03 * (i % 3)), "ae_metal_plain", 0.0, false)
	door.ready_()
	table = Memory.put(self, r, "winter_b", c + Vector3(2.4, 0.9, -2.2), {"mode": "keep", "reach": 6.0, "on_change": func(on): _told(on, "Five bowls and a pan, laid for people who are late.")})
	a.slab(table.then, c + Vector3(2.4, 0.80, -2.2), Vector3(1.3, 0.09, 2.6), "ae_board")
	for s in [-1.0, 1.0]:
		a.block(table.then, c + Vector3(2.4, 0, -2.2 + s * 1.0), Vector3(1.0, 0.72, 0.12), "ae_board")
	for i in 5:
		k.cyl(table.then, 0.11, 0.07, 0.07, c + Vector3(2.4 + (0.42 if i % 2 else -0.42), 0.88, -3.2 + 0.5 * i), a.m("metal_plain"), false, 12)
	table.ready_()
	r.record(self, c + Vector3(6.6, -0.35, 2.4), "f_winter_a", "note", 90.0)
	r.interact(self, c + Vector3(-2.4, 0, 0), "Kneel at", "the hearth", func(gm): gm.start_dialogue("winter_end"), {"id": "winter:hearth", "radius": 2.6, "color": Color("#ffc890"),
		"condition": func(): return GameState.has_flag("echo.winter_a") and GameState.has_flag("echo.winter_b") and not GameState.has_flag("winter.done")})

func _told(on: bool, words: String) -> void:
	if on and not g.motion_lock and _ready_:
		g.show_toast(words, Color("#cfe4f4"), 7.0)

func thin(p: Vector3) -> int:
	for i in THIN.size():
		if Vector2(p.x - THIN[i][0], p.z - r.Z0 - THIN[i][1]).length() < THIN[i][2] * 0.8 and p.y < 22.5:
			return i
	return -1

## Seconds he has stood on something that will not have it.
func give_way(p: Vector3, delta: float) -> bool:
	var i := thin(p)
	if i < 0 or not g.player.is_on_floor():
		_on = maxf(0.0, _on - delta)
		return false
	if _on == 0.0 or i != _last:
		if g.combat != null: g.combat.sfx("hit_stone", p, -4.0, 1.7)
	_last = i
	_on += delta
	if _on > 0.7:
		_on = 0.0
		if g.combat != null:
			g.combat.sfx("slam", p, 0.0, 1.5)
			g.combat.fx.burst("frost", p, Vector3.UP, 2.4)
		return true
	return false

func refresh() -> void:
	_ready_ = true
	var burnt: bool = GameState.has_flag("winter.lit")
	for n in folks:
		a.gone(n, burnt)
	if hearth != null and burnt and not _was:
		_was = true
		hearth.light_energy = 3.0
		var tw := create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(hearth, "light_energy", 0.5, 8.0)
