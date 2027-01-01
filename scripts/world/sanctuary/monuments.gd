extends RefCounted
## Places the Blender-built monuments (tools/blender/build_sanctuary_monuments.py) with simple,
## deliberate colliders: statues are solid cylinders, arches are two piers, nothing is a trimesh
## the camera could snag on. Every placement returns the instance root (or null if the GLB is missing,
## in which case callers fall back to kit primitives).

const DIR := "res://assets/environments/sanctuary_monuments/"
const ScanReskin := preload("res://scripts/world/sanctuary/scan_reskin.gd")
const FILES := {
	"founder_planted": "founder_planted.glb",
	"founder_salute": "founder_raised.glb",
	"founder_kneel": "founder_kneel.glb",
	"pedestal": "founder_pedestal.glb",
	"colossus": "guardian_colossus.glb",
	"queen": "guardian_queen.glb",      # tools/blender/refit/queen.py; the user's sculpture for the statue over Ilyra's hall
	"bell": "order_bell.glb",
	"arch": "gothic_arch.glb",
	"column": "order_column.glb",
	"buttress": "buttress.glb",
	# Kit 2 (tools/blender/build_sanctuary_kit2.py)
	"pillar_a": "order_pillar_a.glb",
	"pillar_b": "order_pillar_b.glb",
	"pillar_c": "order_pillar_c.glb",
	"capital_fallen": "capital_fallen.glb",
	"arch_span": "arch_span.glb",
	"arch_span_broken": "arch_span_broken.glb",
	"bell_flame": "bell_flame.glb",
	"bell_crown": "bell_crown.glb",
	"bell_star": "bell_star.glb",
	"bell_root": "bell_root.glb",
	"bell_blade": "bell_blade.glb",
	"bell_wave": "bell_wave.glb",
	"bell_tower": "bell_tower.glb",
	"blade_0": "blade_monument_0.glb",
	"blade_1": "blade_monument_1.glb",
	"blade_2": "blade_monument_2.glb",
	"blade_3": "blade_monument_3.glb",
	"blade_4": "blade_monument_4.glb",
	"blade_5": "blade_monument_5.glb",
	"blade_6": "blade_monument_6.glb",
	"seven_monument": "seven_blades_monument.glb",
	"citadel": "citadel_far.glb",
	"vault": "vault_bay.glb",
	# Kit 3 (tools/blender/build_sanctuary_kit3.py): hero architecture and puzzle artefacts.
	"portal": "grand_portal.glb",
	"relief": "relief_wall.glb",
	"mech_ring": "mechanism_ring.glb",
	"watcher": "watcher_stone.glb",
	"stele": "order_stele.glb",
	# Sanctum v2 benchmark (tools/blender/build_sanctum_v2.py).
	"sv_bay": "sv_bay.glb",
	"sv_bay_door": "sv_bay_door.glb",
	"sv_pier": "sv_pier.glb",
	"sv_vault": "sv_vault.glb",
	"sv_dais": "sv_dais.glb",
	"sv_medallion": "sv_medallion.glb",
	"sv_blade_plinth": "sv_blade_plinth.glb",
}
## Pieces the camera can never reach (distant silhouettes, high vaults) skip the camera hull.
const NO_CAMERA_HULL := ["citadel", "vault", "mech_ring", "sv_vault", "sv_medallion", "sv_dais", "sv_bay", "sv_bay_door", "sv_pier"]
const Cut := preload("res://scripts/world/sanctuary/sanctuary_stone.gd")
static var _cache := {}
## Colour identity for the Blender kit's neutral materials: warm bone stone with deep-blue joints,
## blued steel, aged bronze, verdigris bands, blue slate. Applied per placement (shared copies).
const PALETTE := {
	"k2_stone": Color("#b09c7c"), "k2_joint": Color("#5e5850"), "k2_bone": Color("#cbb58a"),
	"k2_steel": Color("#9aa1aa"), "k2_steel_dark": Color("#6c727a"), "k2_bronze": Color("#bc8436"),
	"k2_iron": Color("#3a3632"), "k2_slate": Color("#45423d"),
	"stone_arch": Color("#a08c70"), "stone_joint": Color("#5e5850"), "stone_column": Color("#ac9878"),
	"stone_bone": Color("#c4ae86"), "stone_shadow": Color("#2e2b28"), "bronze_old": Color("#7a7454"),
	"blade_iron": Color("#8c939c"), "stone_colossus": Color("#b0aca2"), "stone_plate": Color("#bcae94"),
	"iron_chain": Color("#3a3632"), "bell_bronze": Color("#c48c38"), "bell_band": Color("#6a6a4e"),
	"bell_yoke": Color("#5a3c2a"),
	"sv_lime": Color("#c9bda4"), "sv_lime_dark": Color("#8e8370"), "sv_ashlar": Color("#b3a68c"), "sv_slate": Color("#3a3e4a"),
	"sv_floor": Color("#a89e8b"),
	"sr_lime": Color("#bdb4a2"), "sr_lime_dark": Color("#87806f"), "sr_ashlar": Color("#a39a88"), "sr_slate": Color("#3c3c40"),
	"sr_snow": Color("#eef2f6"),
}
static var _palette_mats := {}

static func _recolour(inst: Node) -> void:
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src != null and not PALETTE.has(src.resource_name) and src.resource_name.begins_with("sv_") and src.vertex_color_use_as_albedo:
				# Sanctum pieces carry baked weathering in the vertex colour, not albedo: wax,
				# flame, glass and roots keep their own colour.
				if not _palette_mats.has(src):
					var plain := src.duplicate() as BaseMaterial3D
					plain.vertex_color_use_as_albedo = false
					if src.resource_name.begins_with("sv_bronze") or src.resource_name == "sv_iron":
						# Underground there is little to reflect: full metal reads as black holes.
						plain.metallic = 0.45
						plain.roughness = 0.5
					_palette_mats[src] = plain
				mi.set_surface_override_material(i, _palette_mats[src])
				continue
			if src == null or not PALETTE.has(src.resource_name):
				continue
			if not _palette_mats.has(src):
				# Stone colours become scanned Megascans stone (gain-matched to the palette colour);
				# metal and bronze keep their flat PBR.
				var scan: Material = ScanReskin.monument_material(src.resource_name, PALETTE[src.resource_name])
				if scan != null:
					_palette_mats[src] = scan
				else:
					var m := src.duplicate() as BaseMaterial3D
					m.albedo_color = PALETTE[src.resource_name]
					_palette_mats[src] = m
			mi.set_surface_override_material(i, _palette_mats[src])

## Sanctum v3 pieces (tools/blender/build_sanctum_v3.py) are named after their files.
## Region pass: richer meshes for the kit-2/3 pieces (same envelopes; colliders still by kind).
const REGION_FILES := {"arch": "sr_arch.glb", "arch_span": "sr_arch_span.glb", "pillar_a": "sr_pillar_a.glb",
	"pillar_b": "sr_pillar_a.glb", "pillar_c": "sr_pillar_c.glb", "portal": "sr_portal.glb"}

static func _file(kind: String) -> String:
	if REGION_FILES.has(kind) and not OS.get_cmdline_user_args().has("--no-region-kit") and ResourceLoader.exists(DIR + String(REGION_FILES[kind])):
		return REGION_FILES[kind]
	if FILES.has(kind):
		return FILES[kind]
	return kind + ".glb" if (kind.begins_with("sv3_") or kind.begins_with("sv4_") or kind.begins_with("sr_")) else ""

## Region kit (tools/blender/build_region_sanctuary.py): on unless --no-region-kit.
static func SR(kind: String) -> bool:
	return available(kind) and not OS.get_cmdline_user_args().has("--no-region-kit")

static func available(kind: String) -> bool:
	var f := _file(kind)
	return f != "" and ResourceLoader.exists(DIR + f)

static func place(parent: Node, kind: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0) -> Node3D:
	if Cut.has(kind):
		var cut := Cut.piece(parent, Cut.SWAP[kind], pos, yaw_deg, s)
		if cut != null:
			_add_colliders(cut, kind, s)
			return cut
	if not available(kind):
		return null
	if not _cache.has(kind):
		_cache[kind] = load(DIR + _file(kind))
	if _cache[kind] == null:
		# A model that fails to load (mid-reimport in the editor, a broken file) is skipped, not fatal.
		push_warning("Monuments: could not load %s; skipped" % (DIR + _file(kind)))
		return null
	var inst := (_cache[kind] as PackedScene).instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3.ONE * s
	_recolour(inst)
	parent.add_child(inst)
	_add_colliders(inst, kind, s)
	_scan_swap(inst, kind)
	if kind == "portal":
		_niche_scans(inst)
	if kind in ["founder_planted", "founder_salute", "founder_kneel"]:
		# Every founder carries a sword of their own (callers that know which founder override it).
		set_sword(inst, (6 if kind == "founder_kneel" else _sword_i % 6))
		if kind != "founder_kneel":
			_sword_i += 1
	return inst

## The portal's niche founders were crude low-poly figures (read as chess pieces): each is hidden
## and the scanned founder statue (the same one the full-size founders use) stands in its place.
static func _niche_scans(inst: Node3D) -> void:
	if not ResourceLoader.exists(SCAN_FOUNDER):
		return
	if not _cache.has(SCAN_FOUNDER):
		_cache[SCAN_FOUNDER] = load(SCAN_FOUNDER)
	for n in inst.find_children("NicheFounder*", "Node3D", true, false):
		var fig := n as Node3D
		var h := 3.4
		var mi := fig as MeshInstance3D
		if mi == null:
			mi = fig.find_child("*", true, false) as MeshInstance3D
		if mi != null and mi.mesh != null:
			h = maxf(mi.get_aabb().size.y, 1.0)
		fig.visible = false
		var scan := (_cache[SCAN_FOUNDER] as PackedScene).instantiate() as Node3D
		for c in scan.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()
		var top := 0.1
		for m in scan.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (m as MeshInstance3D).get_aabb().end.y)
		scan.transform = fig.transform
		scan.scale = Vector3.ONE * (h * 0.95 / top)
		fig.get_parent().add_child(scan)

## The seven founders' swords (tools/blender/build_founder_swords.py): 0 Arden .. 5 Liss, 6 the
## Seventh's broken blade. set_sword() swaps a statue's "Blade" and "Hilt" meshes for founder
## sword `idx`, laid along the old blade (same length, tip end and flat), so poses, the puzzle
## glow (it finds "Blade") and the Seventh's show/hide keep working.
const SWORD_DIR := "res://assets/environments/founder_swords/founder_sword_%d.glb"
static var _sword_i := 0
static var _sword_meshes := {}

static func set_sword(inst: Node, idx: int) -> void:
	var blade := inst.find_child("Blade*", true, false) as MeshInstance3D
	var hilt := inst.find_child("Hilt*", true, false) as MeshInstance3D
	if blade == null or blade.mesh == null:
		return
	var src := _sword_parts(idx)
	if src.is_empty():
		return
	# The old blade's box in its parent's space: its long axis is the blade, and the end away from
	# the old hilt is the tip.
	var bb: AABB = blade.transform * blade.get_aabb()
	var dims := [bb.size.x, bb.size.y, bb.size.z]
	var ax := 0
	for k in range(3):
		if dims[k] > dims[ax]:
			ax = k
	var axis := Vector3.ZERO
	axis[ax] = 1.0
	var c := bb.get_center()
	var hilt_c := c - axis
	if hilt != null and hilt.mesh != null:
		hilt_c = (hilt.transform * hilt.get_aabb()).get_center()
	var tip_dir := axis if (c - hilt_c).dot(axis) >= 0.0 else -axis
	var length: float = dims[ax]
	var guard := c - tip_dir * length * 0.5
	# The flat faces the old blade's widest side.
	var wide := 0
	var best := -1.0
	for k in range(3):
		if k != ax and dims[k] > best:
			best = dims[k]
			wide = k
	var xdir := Vector3.ZERO
	xdir[wide] = 1.0
	var zdir := xdir.cross(tip_dir).normalized()
	# Sword space (glTF Y-up): the blade runs along -Z, the flat faces +Y.
	var basis := Basis(xdir * length, zdir * length, -tip_dir * length)
	var xf := Transform3D(basis, guard)
	for pair in [[blade, src["Blade"]], [hilt, src.get("Hilt")]]:
		var mi: MeshInstance3D = pair[0]
		if mi == null:
			continue
		# The palette recolour left per-surface overrides for the old mesh: the sword keeps its own
		# steel, gilt, bronze and leather.
		mi.material_override = null
		for si in range(mi.get_surface_override_material_count()):
			mi.set_surface_override_material(si, null)
		mi.mesh = pair[1]
		mi.transform = xf

static func _sword_parts(idx: int) -> Dictionary:
	if _sword_meshes.has(idx):
		return _sword_meshes[idx]
	var path := SWORD_DIR % idx
	if not ResourceLoader.exists(path):
		return {}
	var tmp := (load(path) as PackedScene).instantiate()
	var out := {}
	for part in ["Blade", "Hilt"]:
		var mi := tmp.find_child(part + "*", true, false) as MeshInstance3D
		if mi != null:
			out[part] = mi.mesh
	tmp.free()
	if out.size() < 2:
		return {}
	_sword_meshes[idx] = out
	return out

## Scanned replacements for the most geometric Blender pieces. The original meshes stay in the
## tree but hidden (their colliders, camera hull and the puzzle Blade are untouched); a scan of
## the same height takes their place. `--no-scan-swap` keeps the Blender look.
const SCAN_COLUMNS := ["res://assets/megascans/sanctuary/church_column_01.glb", "res://assets/megascans/sanctuary/church_column_02.glb"]
const SCAN_FOUNDER := "res://assets/megascans/sanctuary/roman_statue.glb"
const COLUMN_KINDS := ["column", "pillar_a", "pillar_b"]
const FOUNDER_KINDS := ["founder_planted", "founder_salute"]
static var _swap_i := 0
static var _swap_off := -1

static func _local_aabb(inst: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := inst.global_transform.affine_inverse() * mi.global_transform if inst.is_inside_tree() else mi.transform
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

static var _planted := {}

## Blade / Hilt meshes and transforms, and the bounds, of the planted founder (built once).
static func _planted_ref() -> Dictionary:
	if not _planted.is_empty() or not available("founder_planted"):
		return _planted
	if not _cache.has("founder_planted"):
		_cache["founder_planted"] = load(DIR + FILES["founder_planted"])
	var tmp := (_cache["founder_planted"] as PackedScene).instantiate() as Node3D
	_planted["box"] = _local_aabb(tmp)
	for part in ["Blade", "Hilt"]:
		var mi := tmp.find_child(part, true, false) as MeshInstance3D
		if mi != null:
			_planted[part] = [mi.mesh, mi.transform]
	tmp.free()
	return _planted

## The courtyard's carved knight, `h` metres tall.
static func _knight(parent: Node3D, h: float, yaw: float) -> Node3D:
	var art: GDScript = load("res://scripts/world/sanctuary/courtyard_art.gd")
	if not art.on():
		return null
	var n: Node3D = art.piece(parent, "hc_statue", Vector3.ZERO, yaw, 1.0)
	if n != null:
		var top := 0.1
		for m in n.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, ((m as MeshInstance3D).transform * (m as MeshInstance3D).get_aabb()).end.y)
		n.scale = Vector3.ONE * (h / top)
	return n

## The founder's own sword takes the place of the carved one, under the knight's hands.
static func _into_hands(inst: Node3D, knight: Node3D) -> void:
	var blade := inst.find_child("Blade*", false, false) as MeshInstance3D
	var hilt := inst.find_child("Hilt*", false, false) as MeshInstance3D
	var carved := knight.find_child("Greatsword*", true, false) as Node3D
	if blade == null or carved == null:
		return
	carved.visible = false
	var bb: AABB = blade.transform * blade.get_aabb()
	var f := 3.4 * knight.scale.y / maxf(bb.size.y, 0.1)
	var foot := Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	var move := Transform3D(Basis.from_scale(Vector3.ONE * f), knight.transform * Vector3(0.0, 0.02, -1.14) - foot * f)
	for mi in [blade, hilt]:
		if mi != null:
			mi.transform = move * mi.transform

static func _scan_swap(inst: Node3D, kind: String) -> void:
	if _swap_off < 0:
		_swap_off = 1 if OS.get_cmdline_user_args().has("--no-scan-swap") else 0
	if _swap_off == 1 or not (COLUMN_KINDS.has(kind) or FOUNDER_KINDS.has(kind)):
		return
	var path: String = SCAN_FOUNDER if FOUNDER_KINDS.has(kind) else SCAN_COLUMNS[_swap_i % SCAN_COLUMNS.size()]
	if not ResourceLoader.exists(path):
		return
	# The scan has no raised arm, so a raised-sword founder holds the planted founder's blade
	# upright before its chest instead (the puzzle reads facing, not pose; Blade keeps its name
	# so the glow still finds it).
	var held := kind == "founder_salute"
	_swap_i += 1
	var box := _local_aabb(inst)
	if held:
		var ref := _planted_ref()
		if ref.is_empty():
			return
		box = ref["box"]
		for part in ["Blade", "Hilt"]:
			var mi := inst.find_child(part, true, false) as MeshInstance3D
			if mi != null and ref.has(part):
				mi.mesh = ref[part][0]
				mi.transform = ref[part][1].translated(Vector3(0.0, box.end.y * 0.26, 0.0))
	var blade_z := 0.0
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.name.begins_with("Blade") or mi.name.begins_with("Hilt"):
			if mi.name.begins_with("Blade"):
				blade_z = mi.get_aabb().get_center().z + mi.position.z
			continue
		mi.visible = false
	if FOUNDER_KINDS.has(kind):      # the scan is a pair of legs under drapery, its sword held by nobody: the Order's own carved knight
		var knight := _knight(inst, box.end.y, 180.0 if blade_z > 0.0 else 0.0)
		if knight != null:
			_into_hands(inst, knight)
			return
	if not _cache.has(path):
		_cache[path] = load(path)
	var scan := (_cache[path] as PackedScene).instantiate() as Node3D
	for c in scan.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
	var top := 0.0
	var width := 0.0
	for n in scan.find_children("*", "MeshInstance3D", true, false):
		var ab := (n as MeshInstance3D).get_aabb()
		top = maxf(top, ab.end.y)
		width = maxf(width, maxf(ab.size.x, ab.size.z))
	var h := box.end.y
	if FOUNDER_KINDS.has(kind):
		scan.scale = Vector3.ONE * (h * 0.92 / maxf(top, 0.1))
		scan.rotation_degrees.y = 0.0 if blade_z >= 0.0 else 180.0   # face the planted blade
		scan.position = Vector3(0.0, 0.0, -0.35 * signf(blade_z if blade_z != 0.0 else -1.0))
	else:
		var sy := h / maxf(top, 0.1)
		var sxz := maxf(minf(box.size.x, box.size.z) * 0.62 / maxf(width, 0.1), sy / 2.2)
		scan.scale = Vector3(sxz, sy, sxz)
		scan.rotation_degrees.y = float(_swap_i % 4) * 90.0
	inst.add_child(scan)

## The mesh named "Blade" inside a founder / colossus (for the puzzle's glow).
static func blade_of(inst: Node) -> MeshInstance3D:
	if inst == null:
		return null
	var found := inst.find_children("Blade*", "MeshInstance3D", true, false)
	return found[0] as MeshInstance3D if found.size() > 0 else null

## Sanctum v3: simple boxes. Wall pieces stand on their front plane and run 1.3 m back (+z);
## piers project 1.35 m forward (-z). Floor, vaults, lunettes and roots are visual only.
static func _sv3_colliders(b: StaticBody3D, kind: String) -> void:
	if kind.begins_with("sv4_founder_"):
		_box(b, Vector3(2.9, 13.8, 1.75), Vector3(0.0, 6.9, -0.42))
		return
	if kind.begins_with("sv4_bay_"):
		var wd := {"sv4_bay_e1": 8.6, "sv4_bay_e4": 8.6, "sv4_bay_w1": 8.6, "sv4_bay_s1": 12.4}
		_box(b, Vector3(float(wd.get(kind, 10.0)), 14.0, 1.3), Vector3(0.0, 7.0, 0.65))
		return
	if kind == "sv4_shrine":
		_cyl(b, 6.7, 0.5, Vector3(0.0, 0.25, 0.0))
		for side in [-1.0, 1.0]:
			_box(b, Vector3(1.8, 8.0, 1.5), Vector3(side * 7.6, 4.0, 2.6))
		return
	if kind == "sv4_plinth":
		_cyl(b, 1.9, 2.5, Vector3(0.0, 1.25, 0.0))
		return
	if kind.begins_with("sv3_bay_"):
		var w := float(kind.get_slice("_", kind.get_slice_count("_") - 1)) / 10.0
		if kind.begins_with("sv3_bay_door"):
			for side in [-1.0, 1.0]:
				var sw := w * 0.5 - 1.6
				_box(b, Vector3(sw, 14.0, 1.3), Vector3(side * (1.6 + sw * 0.5), 7.0, 0.65))
			_box(b, Vector3(3.2, 9.3, 1.3), Vector3(0.0, 4.7 + 4.65, 0.65))
		else:
			_box(b, Vector3(w, 14.0, 1.3), Vector3(0.0, 7.0, 0.65))
	match kind:
		"sv3_pier":
			_box(b, Vector3(2.0, 13.8, 1.35), Vector3(0.0, 6.9, -0.675))
		"sv3_screen":
			_box(b, Vector3(27.2, 13.2, 1.3), Vector3(0.0, 6.6, 0.65))
		"sv3_portal":
			for side in [-1.0, 1.0]:
				_box(b, Vector3(3.3, 13.2, 1.3), Vector3(side * 3.35, 6.6, 0.65))
			_box(b, Vector3(3.4, 7.6, 1.3), Vector3(0.0, 5.6 + 3.8, 0.65))
		"sv3_plinth":
			_cyl(b, 1.9, 2.5, Vector3(0.0, 1.25, 0.0))

static func _body(inst: Node3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "MonumentCollision"
	inst.add_child(b)
	return b

static func _cyl(body: StaticBody3D, radius: float, height: float, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

static func _box(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

# Collider dimensions are in the model's own units (the instance scale applies to the body too).
static func _add_colliders(inst: Node3D, kind: String, _s: float) -> void:
	if kind.begins_with("sv3_") or kind.begins_with("sv4_"):
		_sv3_colliders(_body(inst), kind)
		return
	if kind.begins_with("sr_"):
		return   # region kit: the location scripts keep their own (simple) colliders
	if not NO_CAMERA_HULL.has(kind):
		_add_camera_hull(inst)
	var b := _body(inst)
	match kind:
		"founder_planted", "founder_salute":
			_cyl(b, 1.5, 9.0, Vector3(0, 4.5, 0))
		"founder_kneel":
			_cyl(b, 1.8, 6.0, Vector3(0, 3.0, 0))
		"pedestal":
			_cyl(b, 1.95, 1.95, Vector3(0, 0.975, 0))
		"colossus", "queen":
			_cyl(b, 3.3, 19.0, Vector3(0, 9.5, 0))
		"bell":
			_cyl(b, 0.5, 1.0, Vector3(0, 0.5, 0))
		"arch":
			for side in [-1.0, 1.0]:
				_box(b, Vector3(1.3, 5.5, 1.7), Vector3(side * 3.6, 2.75, 0))
		"column":
			_cyl(b, 0.95, 12.0, Vector3(0, 6.0, 0))
		"buttress":
			_box(b, Vector3(2.2, 9.0, 1.8), Vector3(0, 4.5, 0))
		"portal":
			for side in [-1.0, 1.0]:
				_box(b, Vector3(4.4, 14.0, 3.2), Vector3(side * 5.2, 7.0, 0))
			_box(b, Vector3(6.2, 3.8, 3.2), Vector3(0, 12.4, 0))
		"relief":
			_box(b, Vector3(8.6, 4.9, 0.9), Vector3(0, 2.45, 0))
		"sv_bay":
			_box(b, Vector3(10.0, 14.0, 0.9), Vector3(0, 7.0, 0.45))
			_box(b, Vector3(2.0, 13.9, 1.0), Vector3(-5.0, 6.95, -0.35))
		"sv_bay_door":
			for side in [-1.0, 1.0]:
				_box(b, Vector3(3.4, 14.0, 0.9), Vector3(side * 3.3, 7.0, 0.45))
			_box(b, Vector3(3.2, 9.3, 0.9), Vector3(0, 9.35, 0.45))
			_box(b, Vector3(2.0, 13.9, 1.0), Vector3(-5.0, 6.95, -0.35))
		"sv_pier":
			_box(b, Vector3(2.0, 13.9, 1.0), Vector3(0.0, 6.95, -0.35))
		"sv_blade_plinth":
			_box(b, Vector3(3.6, 2.46, 3.6), Vector3(0.0, 1.23, 0.0))
		"watcher":
			_box(b, Vector3(1.1, 2.6, 0.8), Vector3(0, 1.3, 0))
		"stele":
			_box(b, Vector3(1.3, 4.8, 0.8), Vector3(0, 2.4, 0))
		"pillar_a", "pillar_b":
			_box(b, Vector3(3.2, 1.5, 3.2), Vector3(0, 0.75, 0))
			_cyl(b, 1.15, 12.5, Vector3(0, 7.5, 0))
		"pillar_c":
			_box(b, Vector3(3.2, 1.5, 3.2), Vector3(0, 0.75, 0))
			_cyl(b, 1.15, 6.5, Vector3(0, 4.7, 0))
		"capital_fallen":
			_box(b, Vector3(3.0, 1.6, 3.0), Vector3(0, 0.8, 0))
		"seven_monument":
			_cyl(b, 5.6, 1.2, Vector3(0, 0.6, 0))
			_cyl(b, 4.3, 2.9, Vector3(0, 1.45, 0))
			_box(b, Vector3(2.6, 7.0, 1.6), Vector3(0, 6.3, 0))
		"blade_0", "blade_1", "blade_2", "blade_3", "blade_4", "blade_5", "blade_6":
			_box(b, Vector3(5.4, 2.7, 5.4), Vector3(0, 1.35, 0))
			if kind != "blade_6":
				_box(b, Vector3(1.6, 12.0, 0.7), Vector3(0, 8.7, 0))

## Camera-only collision (layer 2) shaped exactly like the visible mesh. The gameplay colliders
## above are simple and smaller than the silhouette (robes flare, capitals overhang, arches have
## no collider over the opening); without this the camera sweep slid straight into the stone.
static func _add_camera_hull(inst: Node3D) -> void:
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var shape := m.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var body := StaticBody3D.new()
		body.name = "MonumentCameraHull"
		body.collision_layer = 2
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		m.add_child(body)

## Puzzle feedback for kit-3 artefacts: the surfaces made of "k3_rune" glow dim (idle) or bright
## (answered). Each instance gets its own material so pieces light independently.
static func set_runes(inst: Node, lit: bool, color: Color = Color("#2ad8c8")) -> void:
	if inst == null:
		return
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null or src.resource_name != "k3_rune":
				continue
			var m := mi.get_surface_override_material(i) as StandardMaterial3D
			if m == null or not m.has_meta("rune"):
				m = (src.duplicate() as StandardMaterial3D)
				m.set_meta("rune", true)
				mi.set_surface_override_material(i, m)
			m.emission = color
			m.albedo_color = color.darkened(0.2) if lit else color.darkened(0.7)
			m.emission_energy_multiplier = 3.0 if lit else 0.35
