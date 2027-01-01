extends RefCounted
## Dresses every kit.room() in both regions with the sculpted interior kit
## (tools/blender/build_interior_kit.py): wall bays, doorway frames, slab floors, vaults and end
## lunettes, and places furniture. Visual only: the rooms' own boxes keep colliding and only
## prop() adds colliders. `--legacy-look` or `--no-interior-kit` leaves the old rooms.

const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const Props := preload("res://scripts/world/props.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const DIR := "res://assets/environments/interior_kit/"
const LANDMARKS := "res://assets/environments/region_landmarks/"   # rl_*: outdoor pieces, seen from afar
const VIS := 60.0
const LONG := {"n": 180.0, "s": 0.0, "w": -90.0, "e": 90.0}

static var _on := -1
static var _mats := {}
static var _scenes := {}

static func on() -> bool:
	if _on < 0:
		_on = 1 if Court.on() and ResourceLoader.exists(DIR + "ik_bay.glb") and not OS.get_cmdline_user_args().has("--no-interior-kit") else 0
	return _on == 1

# ================================================================== materials
static func _paint(base: String, warm: String, cool: String, edge: String, deep: String, moss := -0.4, grain := 0.3) -> ShaderMaterial:
	return Court._stone({"base": Color(base), "warm": Color(warm), "cool": Color(cool), "edge_col": Color(edge), "deep_col": Color(deep), "moss": moss, "grain": grain})

static func _glass(c: String, glow: float) -> StandardMaterial3D:
	var m := Court._metal(c, 0.12, 0.1)
	m.emission_enabled = true
	m.emission = Color(c)
	m.emission_energy_multiplier = glow
	return m

static func mat(id: String, theme: String) -> Material:
	var key := id + ":" + (theme if id in ["ik_stone", "ik_dark", "ik_metal", "ik_cloth", "ik_bark", "ik_rock"] else "")
	if _mats.has(key):
		return _mats[key]
	var v := theme == "vareth"
	var m: Material
	if theme in ["order", "pass"] and id in ["ik_stone", "ik_dark"]:
		# The Order's own monuments: weathered ivory limestone, slate in the recesses, snow in the pass.
		m = _paint("#b3aea0", "#c4b99e", "#80868e", "#e6e0cd", "#3c4048", 0.0, 0.75) if id == "ik_stone" else _paint("#6c727a", "#7d7c78", "#525a66", "#a9adae", "#22262d", 0.0, 0.8)
		if theme == "pass":
			(m as ShaderMaterial).set_shader_parameter("snow_z", -58.0)
		_mats[key] = Court.skinned(id, m)
		return m
	match id:
		"ik_stone":
			m = _paint("#767260", "#8a7c5c", "#545e57", "#bdb594", "#20241d", 0.4, 0.75) if v else _paint("#ad9c7e", "#bda67c", "#857d74", "#e4d6b4", "#352a22", -0.4, 0.5)
			if v:
				m.set_shader_parameter("moss_a", Color("#2c4a1c"))
				m.set_shader_parameter("moss_b", Color("#66823a"))
		"ik_dark": m = _paint("#5f6455", "#726c50", "#485048", "#b8b496", "#1e221c", 0.2, 0.6) if v else _paint("#7a6a54", "#8c7550", "#5e5850", "#cdb78e", "#2e241c", -0.1, 0.5)
		"ik_bark":
			m = _paint("#54452f", "#6a5636", "#3e3a2e", "#94805a", "#19130c", 0.42 if v else 0.0, 1.0)
			var tex := "res://assets/megascans/trees/fir_large_tree_1_Bark"
			if ResourceLoader.exists(tex + "Albedo.png"):
				m.set_shader_parameter("grain_alb", load(tex + "Albedo.png"))
				m.set_shader_parameter("grain_nrm", load(tex + "_normal.png"))
				m.set_shader_parameter("grain_mix", 0.95)
				m.set_shader_parameter("grain", 1.5)
		"ik_rock":
			m = Court._stone({"base": Color("#77745e") if v else Color("#a89a80"), "warm": Color("#918868") if v else Color("#bca883"), "cool": Color("#535b50") if v else Color("#7f7d7a"),
				"edge_col": Color("#c9c3a4"), "deep_col": Color("#2a2a22"), "moss": 0.36 if v else 0.12, "grain": 1.0, "strata": 0.5})
			if v:
				m.set_shader_parameter("moss_a", Color("#2c4a1c"))
				m.set_shader_parameter("moss_b", Color("#66823a"))
		"ik_fungus": m = _paint("#c08243", "#dba257", "#8d6236", "#f0d29a", "#4a2c14")
		"ik_slab": m = Court._stone({"base": Color("#9c8b6e"), "warm": Color("#b0986c"), "cool": Color("#7a7264"), "edge_col": Color("#dac8a0"), "deep_col": Color("#40352a"), "moss": -0.1, "plain": 1.0, "grain": 0.6})
		"ik_wood": m = _paint("#74502f", "#8e6238", "#533c2a", "#bd8c56", "#2a1a10")
		"ik_metal": m = Court._metal("#5f8f7a", 0.5, 0.55) if v else Court._metal("#b98a42", 0.38, 0.75)
		"ik_bronze": m = Court._metal("#7d6338", 0.5, 0.7)
		"ik_slate": m = _paint("#6c727a", "#7d7c78", "#525a66", "#a9adae", "#22262d", 0.0, 0.8)
		"ik_verdigris": m = Court._metal("#4d7a6a", 0.65, 0.4)
		"ik_iron": m = Court._metal("#4a4541", 0.5, 0.6)
		"ik_thatch": m = _paint("#5d6237", "#7a7440", "#46502f", "#a09a5c", "#23250f", 0.3, 1.0)
		"ik_violet":
			m = Court._metal("#4a2a8c", 0.28, 0.1)
			m.emission_enabled = true
			m.emission = Color("#7a3cff")
			m.emission_energy_multiplier = 0.55
		"ik_shingle": m = _paint("#4a4234", "#62513a", "#3a4038", "#8a7a58", "#16140f", 0.3, 1.0)
		"ik_crimson": m = _paint("#6e1420", "#861f22", "#4a1220", "#a8483a", "#260810")
		"ik_gold": m = Court._metal("#c9a04a", 0.36, 0.75)
		"ik_goldtree":
			m = Court._metal("#e8b04a", 0.35, 0.5)
			m.emission_enabled = true
			m.emission = Color("#ffb648")
			m.emission_energy_multiplier = 1.5
		"ik_window": m = _glass("#ffc873", 1.1)
		"ik_linen": m = _paint("#cfc2a4", "#ddcda6", "#a69c88", "#f2e8cc", "#6d5f4a")
		"ik_cloth": m = _paint("#3f6a4c", "#58794a", "#2f4f44", "#93ac74", "#16261c") if v else _paint("#8c2f28", "#a5432c", "#64262a", "#cf7a52", "#35100f")
		"ik_paper": m = _paint("#e0cfa0", "#ecd9a4", "#bda97e", "#fbf0cc", "#7d6440")
		"ik_leather": m = _paint("#6b3b25", "#834a2a", "#45302a", "#b27a4c", "#24130c")
		"ik_clay": m = _paint("#a0603c", "#b87448", "#74503e", "#d99a6a", "#3c2216")
		"ik_herb": m = _paint("#5c7434", "#7a8a3c", "#435a34", "#a5b05c", "#1f2a14")
		"ik_glass_a": m = _glass("#c8801e", 0.35)
		"ik_glass_b": m = _glass("#2f8f84", 0.3)
		"ik_wax": m = Court._metal("#f0dfb4", 0.6, 0.0)
		"ik_glow":
			m = Court._metal("#ffd58a", 0.5, 0.0)
			m.emission_enabled = true
			m.emission = Color("#ffb04c")
			m.emission_energy_multiplier = 3.0
		"ik_rune":
			m = Court._metal("#1f6a5c", 0.4, 0.0)
			m.emission_enabled = true
			m.emission = Color("#48e0b8")
			m.emission_energy_multiplier = 1.4
		_: m = Court.mat(id)
	_mats[key] = Court.skinned(id, m)
	return m

## Coursed masonry for the room boxes themselves (seen between and behind the bays).
static func masonry(dark := false) -> ShaderMaterial:
	return Court._stone({"base": Color("#6f604b") if dark else Color("#b09b76"), "warm": Color("#806b4a") if dark else Color("#c2a878"), "cool": Color("#565047") if dark else Color("#867c6d"),
		"edge_col": Color("#dcc9a0"), "deep_col": Color("#33281f"), "moss": -0.2, "plain": 1.0, "course": Vector3(0.95, 0.46, 0.5), "grain": 0.5})

# ================================================================== pieces
static func piece(parent: Node, kind: String, pos: Vector3, yaw: float, s: Vector3, theme: String, shadow := false) -> Node3D:
	if not _scenes.has(kind):
		var path := (LANDMARKS if kind.begins_with("rl_") else DIR) + kind + ".glb"
		if not ResourceLoader.exists(path):
			path = LANDMARKS + kind + ".glb"
		_scenes[kind] = load(path) if ResourceLoader.exists(path) else null
	if _scenes[kind] == null:
		return null
	var inst := (_scenes[kind] as PackedScene).instantiate() as Node3D
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null and sm.resource_name.begins_with("ik_"):
				mi.set_surface_override_material(i, mat(sm.resource_name, theme))
		mi.visibility_range_end = 0.0 if kind.begins_with("rl_") else VIS
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.position = pos
	inst.rotation_degrees.y = yaw
	inst.scale = s
	parent.add_child(inst)
	return inst

const SOLID := {"ik_bed": Vector3(2.5, 4.8, 2.4), "ik_bed_b": Vector3(2.5, 4.8, 2.4), "ik_cabinet": Vector3(2.1, 2.5, 0.55), "ik_table_med": Vector3(1.9, 0.9, 0.85),
	"ik_desk": Vector3(1.9, 0.9, 0.85), "ik_desk_b": Vector3(1.9, 0.9, 0.85), "ik_rack": Vector3(2.7, 2.2, 0.6), "ik_barrel": Vector3(0.75, 1.0, 0.75), "ik_crate": Vector3(1.0, 0.8, 0.8),
	"ik_sacks": Vector3(1.3, 0.7, 0.8), "ik_candelabrum": Vector3(0.4, 1.8, 0.4), "ik_hearth": Vector3(3.2, 4.0, 1.1), "ik_tomb": Vector3(1.6, 1.2, 2.9), "ik_screen": Vector3(1.8, 1.9, 0.5),
	"ik_pipe": Vector3(4.0, 0.9, 0.7), "ik_chair": Vector3(0.5, 0.9, 0.5)}

## The scanned pieces that stand in for the hand-made ones (kind: prop, size).
const SCAN := {"ik_barrel": ["barrel", 1.14], "ik_crate": ["crate", 1.25], "ik_cabinet": ["cabinet", Vector3(1.12, 1.02, 0.62)]}

## Furniture with a plain box collider. Wall-backed pieces (cabinet, rack, hearth) sit in front of y=0.
static func prop(k, parent: Node, kind: String, pos: Vector3, yaw := 0.0, s := 1.0, theme := "sanctuary", solid := true) -> Node3D:
	if SCAN.has(kind) and Props.on():
		var q: Array = SCAN[kind]
		var sc: Variant = q[1] * s
		return Props.wall(k, parent, q[0], pos, yaw, {"s": sc, "solid": solid}) if kind == "ik_cabinet" else Props.put(k, parent, q[0], pos, yaw, {"s": sc, "solid": solid})
	var n := piece(parent, kind, pos, yaw, Vector3.ONE * s, theme, true)
	if n == null:
		return null
	if solid and SOLID.has(kind):
		var size: Vector3 = SOLID[kind] * s
		var back := -size.z * 0.5 if kind in ["ik_cabinet", "ik_rack", "ik_hearth"] else 0.0
		k.collider(parent, size, pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, size.y * 0.5, back), Vector3(0.0, yaw, 0.0))
	return n

## Candles or a hanging lantern with its own light. `drop` is the chain's length above the lantern.
static func lantern(k, parent: Node, hook: Vector3, energy := 0.8, reach := 8.0, theme := "sanctuary", col := Color("#ffbe72")) -> void:
	piece(parent, "ik_lantern", hook - Vector3(0.0, 1.24, 0.0), 0.0, Vector3.ONE, theme)
	k.light(parent, hook - Vector3(0.0, 1.0, 0.0), col, energy, reach)

static func candles(k, parent: Node, pos: Vector3, energy := 0.9, reach := 8.0, theme := "sanctuary") -> void:
	prop(k, parent, "ik_candelabrum", pos, 0.0, 1.0, theme)
	k.light(parent, pos + Vector3(0.0, 2.1, 0.0), Color("#ffb864"), energy, reach)

static func bunch(k, parent: Node, items: Array, theme := "sanctuary") -> void:
	for e in items:
		prop(k, parent, e[0], e[1], e[2] if e.size() > 2 else 0.0, e[3] if e.size() > 3 else 1.0, theme)

# ================================================================== rooms
static func _spot(side: String, t: float, half: float) -> Vector3:
	match side:
		"n": return Vector3(t, 0.0, -half)
		"s": return Vector3(t, 0.0, half)
		"w": return Vector3(-half, 0.0, t)
	return Vector3(half, 0.0, t)

## opts: skip (sides left bare), vault (bool), floor (bool), rise (vault height), plain (no bays).
static func dress(k, parent: Node, c: Vector3, size: Vector3, gaps: Array, ceiling: bool, theme: String, opts: Dictionary = {}) -> void:
	var root := Node3D.new()
	root.name = "InteriorDress"
	root.position = c
	parent.add_child(root)
	var sfx := "_v" if theme == "vareth" else ""
	var along_x := size.x >= size.z
	var span := size.z if along_x else size.x
	var length := size.x if along_x else size.z
	var vault: bool = ceiling and size.y >= 4.6 and bool(opts.get("vault", true))
	var rise: float = minf(float(opts.get("rise", clampf(span * 0.24, 0.8, 2.8))), size.y * 0.36) if vault else 0.0
	var spring := size.y - rise
	var tiers := maxi(1, int(round(spring / 6.8)))
	var bay_h := spring / float(tiers)
	var want := clampf(bay_h * 0.64, 2.3, 4.4)
	for side in LONG:
		if side in opts.get("skip", []):
			continue
		var wall_len := size.x if side in ["n", "s"] else size.z
		var half := size.z * 0.5 if side in ["n", "s"] else size.x * 0.5
		var yaw: float = LONG[side]
		var cuts: Array = []
		for gp in gaps:
			if String(gp["side"]) == side:
				cuts.append(gp)
		cuts.sort_custom(func(a, b): return float(a["center"]) < float(b["center"]))
		for tier in range(tiers):
			var y0 := bay_h * tier
			var at := -wall_len * 0.5
			var runs: Array = []
			for gp in cuts:
				if float(gp.get("height", 3.0)) < y0 + 0.4:
					continue
				var gw: float = float(gp["width"]) * 0.5
				runs.append([at, float(gp["center"]) - gw * 1.5])
				at = float(gp["center"]) + gw * 1.5
			runs.append([at, wall_len * 0.5])
			for run in runs:
				var L: float = run[1] - run[0]
				if L < 0.9:
					continue
				var n := maxi(1, int(round(L / want)))
				var w := L / float(n)
				if tier == 0:
					var bx: bool = side in ["n", "s"]
					k.camera_blocker(root, Vector3(L, spring, 0.7) if bx else Vector3(0.7, spring, L), _spot(side, (run[0] + run[1]) * 0.5, half) + Vector3(0.0, spring * 0.5, 0.0), true)      # and Kael does not stand with a shoulder in the carving
				for i in range(n):
					# The carved emblem marks the middle of a wall; quieter lancets fill the rest.
					var carved: bool = n == 1 and L > 2.4 or n > 1 and i == n / 2 and tier == 0
					piece(root, "ik_bay" + ("" if carved else ("_vb" if theme == "vareth" else "_b")) + (sfx if carved else ""), _spot(side, run[0] + w * (i + 0.5), half) + Vector3(0.0, y0, 0.0), yaw, Vector3(w / 4.0, bay_h / 6.0, clampf(w / 3.6, 0.7, 1.0)), theme)
		for gp in cuts:
			var gh := float(gp.get("height", 3.0))
			if gh < size.y - 0.5:
				var hood := minf(1.0, (size.y - gh) / 1.7) if side in (["n", "s"] if along_x else ["w", "e"]) and vault else 1.0
				piece(root, "ik_door" + sfx, _spot(side, float(gp["center"]), half), yaw, Vector3(float(gp["width"]) / 3.0, gh / 4.0 * clampf(hood, 0.9, 1.0), 1.0), theme)
	if vault:
		var n := maxi(1, int(round(length / 4.0)))
		for i in range(n):
			var t := -length * 0.5 + length / n * (i + 0.5)
			piece(root, "ik_vault" + sfx, Vector3(t, spring, 0.0) if along_x else Vector3(0.0, spring, t), 0.0 if along_x else 90.0, Vector3(length / n / 4.0, rise / 2.6, span / 10.0), theme)
		for sg in [-1.0, 1.0]:   # the camera stays under the vault's haunches
			var host := Node3D.new()
			host.position = Vector3(0.0, spring + rise * 0.62, sg * span * 0.43) if along_x else Vector3(sg * span * 0.43, spring + rise * 0.62, 0.0)
			host.rotation = Vector3(sg * 0.85, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, -sg * 0.85)
			root.add_child(host)
			k.camera_blocker(host, Vector3(length, 0.3, span * 0.3) if along_x else Vector3(span * 0.3, 0.3, length))
		for side in (["w", "e"] if along_x else ["n", "s"]):
			if not side in opts.get("skip", []):
				piece(root, "ik_lunette", _spot(side, 0.0, length * 0.5) + Vector3(0.0, spring, 0.0), LONG[side], Vector3(span / 10.0, rise / 2.6, 1.0), theme)
	if bool(opts.get("floor", true)):
		floor_slabs(root, Vector3.ZERO, Vector2(size.x, size.z), theme, String(opts.get("slab", "ik_floor")))

## Dresses a straight passage between floor points a and b (sheared along stairs): wall bays, a
## vault and slabs on level runs. w and h are its clear width and height.
static func corridor(k, parent: Node, a: Vector3, b: Vector3, w: float, h: float, theme: String, opts: Dictionary = {}) -> void:
	var d := b - a
	var run := Vector3(d.x, 0.0, d.z)
	var length := run.length()
	if length < 0.8:
		return
	var n := maxi(1, int(round(length / clampf(h * 0.75, 2.2, 3.6))))
	var step := d / float(n)
	var right := Vector3(-run.z, 0.0, run.x) / length
	var sfx := "_v" if theme == "vareth" else ""
	var rise: float = minf(w * 0.3, h * 0.3)
	var spring := h - rise
	for i in range(n):
		var c := a + step * (i + 0.5)
		for sg in [-1.0, 1.0]:
			# Kit front is local -Z: point it at the passage's centre line.
			var out: Vector3 = right * sg
			var along: Vector3 = step * -sg
			var bay := piece(parent, "ik_bay_vb" if theme == "vareth" else "ik_bay_b", Vector3.ZERO, 0.0, Vector3.ONE, theme)
			if bay != null:
				bay.transform = Transform3D(Basis(along / 4.0 * (1.0 if along.cross(Vector3.UP).dot(out) > 0.0 else -1.0), Vector3.UP * (spring / 6.0), out * 0.62), c + out * w * 0.5)
		if bool(opts.get("vault", true)):
			var va := piece(parent, "ik_vault" + sfx, Vector3.ZERO, 0.0, Vector3.ONE, theme)
			if va != null:
				va.transform = Transform3D(Basis(step / 4.0, Vector3.UP * (rise / 2.6), right * (w / 10.0)), c + Vector3.UP * spring)
		if absf(d.y) < 0.2:
			var fl := piece(parent, "ik_floor", Vector3.ZERO, 0.0, Vector3.ONE, theme)
			if fl != null:
				fl.transform = Transform3D(Basis(step / 4.0, Vector3.UP, right * (w / 4.0)), c - Vector3.UP * 0.022)

static func floor_slabs(parent: Node, c: Vector3, size: Vector2, theme: String, kind := "ik_floor") -> void:
	var nx := maxi(1, int(round(size.x / 4.0)))
	var nz := maxi(1, int(round(size.y / 4.0)))
	for i in range(nx):
		for j in range(nz):
			piece(parent, kind, c + Vector3(-size.x * 0.5 + size.x / nx * (i + 0.5), -0.022, -size.y * 0.5 + size.y / nz * (j + 0.5)), 180.0 * float((i + j) % 2), Vector3(size.x / nx / 4.0, 1.0, size.y / nz / 4.0), theme)

## Sculpted leaves over a WorldDoor's panel: planked bronze doors, or a grate where it was bars.
static func leaf(visual: Node3D, size: Vector3, barred: bool, theme: String) -> void:
	for n in visual.get_children():
		(n as Node3D).visible = false
	piece(visual, "ik_grate" if barred else "ik_gate", Vector3.ZERO, 0.0, Vector3(size.x / 3.0, size.y / 4.0, clampf(size.z / 0.3, 0.9, 1.8)), theme)
	if not barred:
		var back := MeshInstance3D.new()   # closes the joint between the leaves
		back.mesh = BoxMesh.new()
		(back.mesh as BoxMesh).size = Vector3(size.x * 0.96, size.y * 0.98, 0.06)
		back.position.y = size.y * 0.49
		back.material_override = mat("ik_iron", theme)
		visual.add_child(back)
