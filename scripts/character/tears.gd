extends Node3D
## Wet eyes: a line of water down each cheek, laid on the face itself, with a drop running down it now and then.
## `k` 0..1 how far it has got. actor.gd::weep makes it.

const CODE := "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float k = 0.0; uniform float at = 0.0;
void fragment() {
	float edge = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	float bead = exp(-pow((UV.y - at) * 13.0, 2.0));
	float wet = step(UV.y, k) * edge * (0.55 + 0.45 * bead);
	ALBEDO = vec3(0.96, 0.95, 0.95); ROUGHNESS = 0.04; SPECULAR = 0.9; METALLIC = 0.0;
	NORMAL = normalize(NORMAL + TANGENT * (UV.x - 0.5) * 1.4);
	ALPHA = wet * (0.16 + 0.34 * bead);
}"
var k := 0.0
var want := 0.0
var t := 0.0
var mats: Array[ShaderMaterial] = []

static func on(sk: Skeleton3D, head: MeshInstance3D, eyes: MeshInstance3D, bone: int) -> Node3D:
	var hook := BoneAttachment3D.new()
	hook.bone_name = sk.get_bone_name(bone)
	sk.add_child(hook)
	var n = load("res://scripts/character/tears.gd").new()
	hook.add_child(n)
	n.transform = sk.get_bone_global_rest(bone).affine_inverse()
	n.lay(head, eyes)
	return n

func lay(head: MeshInstance3D, eyes: MeshInstance3D) -> void:
	var e := eyes.mesh.get_aabb()
	var c := e.get_center()
	var front := 1.0 if head.mesh.get_aabb().get_center().z < c.z else -1.0
	var pts: PackedVector3Array = head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var half := e.size.x * 0.5
	for s in [-1.0, 1.0]:
		var line: Array[Vector3] = []
		for i in 9:
			var v := i / 8.0
			var x: float = c.x + s * (half - 0.0135 + 0.007 * v)
			var y := c.y - 0.013 - 0.052 * v
			var near: Array = []      # the skin there: the nearest few of its points, weighed
			for p in pts:
				if (p.z - c.z) * front < -0.03: continue
				var d := Vector2(p.x - x, p.y - y).length()
				if d < 0.012: near.append([d, p.z])
			if near.is_empty(): continue
			var zz := 0.0
			var ww := 0.0
			for q in near:
				var w := pow(1.0 - float(q[0]) / 0.012, 2.0) + 0.0001
				zz += float(q[1]) * w
				ww += w
			line.append(Vector3(x, y, zz / ww + front * 0.0011))
		if line.size() < 4: continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in line.size():
			for h in [0.0, 1.0]:
				st.set_uv(Vector2(h, float(i) / (line.size() - 1)))
				st.set_normal(Vector3(s * 0.35, 0, front).normalized())
				st.set_tangent(Plane(1, 0, 0, 1))
				st.add_vertex(line[i] + Vector3((h - 0.5) * 0.0032, 0, -front * absf(h - 0.5) * 0.0006))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = CODE
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mats.append(m)

func _process(delta: float) -> void:
	k = move_toward(k, want, delta * 0.45)
	t += delta
	visible = k > 0.01
	for i in mats.size():
		mats[i].set_shader_parameter("k", k)
		mats[i].set_shader_parameter("at", fmod(t * 0.30 + i * 0.45, 1.6))
