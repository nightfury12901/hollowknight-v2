extends RefCounted
## Gives plain-coloured surfaces real grain. Many props carry only one flat colour (copper trim,
## timber, iron, bronze), which reads as "no shader" beside the painted stone. This runs once after
## both regions are built and adds worn colour, roughness and bumps to those materials in place;
## the colour each artist picked stays the base. Rollback: --no-surface-detail.
const SURF := "res://assets/megascans/surfaces/oxidized_copper_sheet/oxidized_copper_sheet_"

static var _tex := {}
static var _done := {}
static var _turned := {}
static var _plain := {}

static func on() -> bool:
	return not OS.get_cmdline_user_args().has("--no-surface-detail")

static func apply(root: Node) -> String:
	if root == null or not on():
		return "off"
	var walls := 0
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if n is MeshInstance3D:
			if (n as MeshInstance3D).skin != null or n.get_parent() is Skeleton3D:
				continue   # characters and animals: a projected texture would swim over them
			mesh = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			mesh = (n as MultiMeshInstance3D).multimesh.mesh
		if mesh == null:
			continue
		var gi := n as GeometryInstance3D
		for i in mesh.get_surface_count():
			var m: Material = gi.material_override
			if m == null and gi is MeshInstance3D:
				m = (gi as MeshInstance3D).get_active_material(i)
			if m == null:
				m = mesh.surface_get_material(i)
			if m is StandardMaterial3D:
				var kind := _detail(m as StandardMaterial3D)
				if kind == "wood" and mesh is BoxMesh and gi is MeshInstance3D:
					var s := (mesh as BoxMesh).size
					if maxf(s.x, s.z) > s.y:
						_wear(gi as MeshInstance3D, i, _lengthwise(m as StandardMaterial3D))
			elif m is ShaderMaterial and gi is MeshInstance3D and _unpainted_stone(m as ShaderMaterial, mesh, i):
				var tall := gi.get_aabb().size.y * gi.global_transform.basis.get_scale().y > 1.6
				_wear(gi as MeshInstance3D, i, _coursed(m as ShaderMaterial, tall))
				walls += 1
	return "materials=%d walls=%d" % [_done.size(), walls]

static func _wear(mi: MeshInstance3D, i: int, m: Material) -> void:
	if mi.material_override != null:
		mi.material_override = m
	else:
		mi.set_surface_override_material(i, m)

## Adds grain to one flat material, once. Returns what it was treated as ("" = left alone).
static func _detail(m: StandardMaterial3D) -> String:
	if _done.has(m):
		return _done[m]
	var c := m.albedo_color
	if m.albedo_texture != null or m.normal_texture != null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
			or m.vertex_color_use_as_albedo or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or c.v < 0.06 \
			or (m.emission_enabled and m.emission_energy_multiplier > 0.5):
		return ""
	var kind := "clay"
	if m.metallic > 0.3:
		kind = "patina" if c.h > 0.3 and c.h < 0.56 and c.s > 0.15 and ResourceLoader.exists(SURF + "BaseColor.jpg") else "metal"
	elif c.h > 0.02 and c.h < 0.14 and c.s > 0.3 and c.v < 0.7:
		kind = "wood"
	_done[m] = kind
	m.uv1_triplanar = true
	m.normal_enabled = true
	if kind == "patina":
		m.albedo_texture = load(SURF + "BaseColor.jpg")
		m.normal_texture = load(SURF + "Normal.jpg")
		m.albedo_color = Color(1.0, 0.84, 0.72)   # aged green-brown, not bright teal
		m.metallic = minf(m.metallic, 0.45)     # verdigris is a mineral crust, not bare metal
		m.roughness = maxf(m.roughness, 0.62)
		m.uv1_scale = Vector3.ONE * 0.8
		return kind
	m.albedo_texture = _grain(kind, "alb")
	m.normal_texture = _grain(kind, "nrm")
	m.roughness_texture = _grain(kind, "rgh")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.albedo_color = Color(minf(c.r * 1.3, 1.0), minf(c.g * 1.3, 1.0), minf(c.b * 1.3, 1.0), c.a)
	m.roughness = minf(m.roughness * 1.25, 1.0)
	m.normal_scale = {"metal": 0.7, "wood": 1.0, "clay": 0.8}[kind]
	m.uv1_scale = Vector3.ONE * float({"metal": 0.7, "wood": 0.9, "clay": 0.6}[kind])
	return kind

## The same timber with its grain running along a beam that lies flat.
static func _lengthwise(m: StandardMaterial3D) -> StandardMaterial3D:
	if not _turned.has(m):
		var t := m.duplicate() as StandardMaterial3D
		t.albedo_texture = _grain("wood_h", "alb")
		t.normal_texture = _grain("wood_h", "nrm")
		t.roughness_texture = _grain("wood_h", "rgh")
		_turned[m] = t
	return _turned[m]

## Painted stone reads wear and shadow from vertex colours. A plain box has none, which the shader
## takes as "all worn edge" and paints as pale blotches.
static func _unpainted_stone(m: ShaderMaterial, mesh: Mesh, i: int) -> bool:
	if m.shader == null or not m.shader.resource_path.ends_with("painted_stone.gdshader"):
		return false
	var p = m.get_shader_parameter("plain")
	if p != null and float(p) > 0.5:
		return false
	if mesh is PrimitiveMesh:
		return true
	return mesh is ArrayMesh and ((mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) == 0

static func _coursed(m: ShaderMaterial, tall: bool) -> ShaderMaterial:
	var key := [m, tall]
	if not _plain.has(key):
		var d := m.duplicate() as ShaderMaterial
		d.set_shader_parameter("plain", 1.0)
		var st = m.get_shader_parameter("strata")
		if tall and (st == null or float(st) <= 0.0):
			d.set_shader_parameter("course", Vector3(1.2, 0.55, 1.0))
		_plain[key] = d
	return _plain[key]

## Seamless wear maps from noise: wood = long fibres, metal = blotches and fine scratches, clay = soft mottling.
static func _grain(kind: String, map: String) -> Texture2D:
	var key := kind + map
	if _tex.has(key):
		return _tex[key]
	var fine := FastNoiseLite.new()
	fine.seed = 11
	fine.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fine.fractal_octaves = 5
	fine.frequency = {"wood": 0.03, "wood_h": 0.03, "metal": 0.022, "clay": 0.012}[kind]
	var img: Image
	match kind:
		"wood":
			img = fine.get_seamless_image(512, 32)
		"wood_h":
			img = fine.get_seamless_image(32, 512)
		_:
			img = fine.get_seamless_image(512, 512)
	img.convert(Image.FORMAT_L8)
	if img.get_width() != img.get_height():
		img.resize(512, 512, Image.INTERPOLATE_CUBIC)
	var h := img.get_data()
	var lo: float = {"metal": 0.5, "clay": 0.62}.get(kind, 0.42)
	var alb := PackedByteArray()
	var rgh := PackedByteArray()
	alb.resize(h.size())
	rgh.resize(h.size())
	var lut_a := PackedByteArray()
	var lut_r := PackedByteArray()
	for v in 256:
		var t := smoothstep(0.15, 0.85, v / 255.0)
		lut_a.append(int(255.0 * lerpf(lo, 1.0, t)))
		lut_r.append(int(255.0 * lerpf(1.0, 0.55, t)))
	for i in h.size():
		alb[i] = lut_a[h[i]]
		rgh[i] = lut_r[h[i]]
	for e in [["alb", alb], ["rgh", rgh]]:
		var o := Image.create_from_data(512, 512, false, Image.FORMAT_L8, e[1])
		o.generate_mipmaps()
		_tex[kind + e[0]] = ImageTexture.create_from_image(o)
	img.convert(Image.FORMAT_RGBA8)
	img.bump_map_to_normal_map(3.0 if kind.begins_with("wood") else 2.0)
	img.generate_mipmaps()
	_tex[kind + "nrm"] = ImageTexture.create_from_image(img)
	return _tex[key]
