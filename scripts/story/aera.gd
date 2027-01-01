extends "res://scripts/story/actor.gd"
## The hooded woman. A slight body in a travelling cloak with the hood up; her face stays in it until Chapter 6.
## The hood and cloak are made here: a cowl on the head, a mantle on the shoulders and a long back that hangs and swings.

const BODY := "ae_scholar_b"
const WOOL := Color(0.105, 0.115, 0.125)

var _mantle: Node3D
var _was := Vector3.ZERO
var _sway := Vector2.ZERO

func wear() -> bool:
	# The same woman under the hood as without it; her hair is up inside it. `--cast1` = the plain figure from before.
	if CharacterModel.path_of("aera").contains("_v2") and setup("aera"):
		for x in model.find_children("*", "MeshInstance3D", true, false):
			if String(x.name).to_lower().begins_with("hair"): x.visible = false
	elif not setup(BODY, "", 0.97):
		return false
	for x in model.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and not (m.resource_name.contains("skin") or m.resource_name.contains("head") or m.resource_name.contains("eye")):
				var d := m.duplicate() as BaseMaterial3D
				d.albedo_color = Color(0.42, 0.44, 0.47)
				mi.set_surface_override_material(i, d)
			elif m != null:      # nobody sees her face: it is only darker than the rest
				var d := m.duplicate() as BaseMaterial3D
				d.albedo_color = Color(0.05, 0.05, 0.06)
				d.metallic_specular = 0.0
				d.roughness = 1.0
				d.emission_enabled = false
				mi.set_surface_override_material(i, d)
	var wool := StandardMaterial3D.new()
	wool.albedo_color = WOOL
	wool.roughness = 0.95
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	wool.rim_enabled = true
	wool.rim = 0.25
	var n := FastNoiseLite.new()
	n.frequency = 0.35
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.as_normal_map = true
	tex.seamless = true
	wool.normal_enabled = true
	wool.normal_texture = tex
	wool.normal_scale = 0.5
	wool.uv1_scale = Vector3(5, 5, 5)
	_piece("head", _hood(), wool, Vector3(0, 0.055, 0.0))
	_mantle = Node3D.new()
	add_child(_mantle)
	var c := MeshInstance3D.new()
	c.mesh = _cloak()
	c.material_override = wool
	_mantle.add_child(c)
	for x in find_children("*", "GeometryInstance3D", true, false):
		(x as Node).add_to_group("fight_piece")
	return true

func _piece(bone: String, mesh: Mesh, mat: Material, off: Vector3) -> void:
	var i := bone_id(bone)
	var hook := BoneAttachment3D.new()
	hook.bone_name = sk.get_bone_name(i)
	sk.add_child(hook)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	hook.add_child(mi)
	var rest := sk.get_bone_global_rest(i)
	# Made facing -Z like the actor; the skeleton may stand the other way round inside its model.
	var turn_ := (global_basis.orthonormalized().inverse() * sk.global_basis.orthonormalized()).inverse()
	mi.transform = rest.affine_inverse() * Transform3D(turn_, rest.origin + turn_ * off)

## A cowl: open in front, deep enough to keep the face dark, falling to a point behind.
func _hood() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 14
	var cols := 24
	var at_ := func(i: int, j: int) -> Vector3:
		var v := float(i) / rows                 # 0 the edge round the face .. 1 behind the head
		var a := lerpf(-2.25, 2.25, float(j) / cols)      # from under one cheek, over the crown, to the other
		var r := lerpf(0.148, 0.165, sin(v * PI)) * (1.0 - 0.42 * pow(v, 3.0)) * sqrt(maxf(0.0, 1.0 - pow(v, 7.0)))
		var z := lerpf(-0.175, 0.20, v)
		var y := cos(a) * r * 1.22 + 0.03 - 0.05 * v * v
		var x := sin(a) * r
		if absf(a) > 1.6:                        # below the ears it runs down to the shoulders
			y -= (absf(a) - 1.6) * 0.20
			x *= 1.0 + (absf(a) - 1.6) * 0.45
		if v < 0.08:
			y += 0.006
		return Vector3(x, y, z)
	for i in rows:
		for j in cols:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_uv(Vector2(float(q[1]) / cols, float(q[0]) / rows))
				st.set_smooth_group(0)
				st.add_vertex(at_.call(q[0], q[1]))
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## From the collar down to the calves, open in front, with folds that deepen toward the hem.
func _cloak() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 22
	var cols := 48
	var at_ := func(i: int, j: int) -> Vector3:
		var v := float(i) / rows
		var u := float(j) / cols
		var a := lerpf(-2.62, 2.62, u)           # 0 = straight behind (+Z)
		var y := lerpf(0.055, -1.17, v)
		var r := 0.085 + 0.155 * smoothstep(0.0, 0.16, v) + 0.17 * v * v
		var fold := sin(a * 7.0 + 0.6) * 0.030 * v + sin(a * 17.0) * 0.009 * v
		r += fold
		return Vector3(sin(a) * r * 1.16, y + 0.012 * sin(a * 5.0) * v, cos(a) * r * (0.80 + 0.12 * v) + 0.02 + 0.05 * v)
	for i in rows:
		for j in cols:
			for q in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
				st.set_uv(Vector2(float(q[1]) / cols * 2.0, float(q[0]) / rows))
				st.set_smooth_group(0)
				st.add_vertex(at_.call(q[0], q[1]))
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _process(delta: float) -> void:
	super._process(delta)
	if _mantle == null or delta <= 0.0:
		return
	var neck := bone_at("neck_01")
	var v := (global_position - _was) / delta
	_was = global_position
	if v.length() > 12.0:
		v = Vector3.ZERO
	var l := global_basis.orthonormalized().inverse() * v
	_sway = _sway.lerp(Vector2(clampf(-l.z * 0.085, -0.1, 0.42), clampf(l.x * 0.05, -0.2, 0.2)), 1.0 - exp(-delta * 4.0))
	var t := Time.get_ticks_msec() * 0.001
	_mantle.global_transform = Transform3D(global_basis.orthonormalized() * Basis(Vector3.RIGHT, -_sway.x - 0.012 * sin(t * 1.7)) * Basis(Vector3.BACK, _sway.y + 0.01 * sin(t * 1.1)), neck)
