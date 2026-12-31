extends MeshInstance3D
## A standing flame: three crossed sheets cut by noise. Grows and dies by `size_`.

static var _mesh: ArrayMesh
static var _shader: Shader
var size_ := 1.0

func setup(s: float) -> void:
	size_ = s
	if _mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 3:
			var d := Vector3.RIGHT.rotated(Vector3.UP, PI * i / 3.0) * 0.62
			for v in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
				st.set_uv(Vector2(v[0] * 0.5 + 0.5, v[1]))
				st.set_uv2(Vector2(i, 0))
				st.add_vertex(d * v[0] + Vector3.UP * v[1] * 2.0)
		_mesh = st.commit()
		_shader = Shader.new()
		_shader.code = "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
varying float sd;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { sd = fract(dot(MODEL_MATRIX[3].xz, vec2(0.37, 0.71))) * 30.0 + UV2.x * 7.0; }
// One tongue: x across it, y up it. It leans and tears, more the higher it gets.
float tongue(vec2 u, float at, float tall, float s0, float t) {
	float y = u.y / tall;
	if (y > 1.0) return 0.0;
	float x = (u.x - at) * 2.6 + (vn(vec2(y * 1.7 - t * 1.1, s0)) - 0.5) * 1.5 * y + (vn(vec2(y * 5.0 - t * 2.6, s0 + 3.0)) - 0.5) * 0.5 * y;
	float n = vn(vec2(x * 2.2 + s0, y * 2.1 - t * 1.9)) * 0.62 + vn(vec2(x * 5.0 - s0, y * 4.6 - t * 3.1)) * 0.38;
	float w = 0.92 * smoothstep(-0.25, 0.20, y) * pow(1.0 - y, 0.62) + 0.06;
	return smoothstep(0.0, 0.55, w - abs(x) * (0.8 + 0.5 * n)) * smoothstep(y * 0.92 - 0.16, y * 0.92 + 0.20, n + 0.05) * smoothstep(1.0, 0.8, y);
}
void fragment() {
	vec2 u = UV; float t = TIME * 1.35 + sd;
	float b = tongue(u, 0.5 + 0.05 * sin(t * 0.7), 1.0, sd, t);
	b = max(b, tongue(u, 0.27, 0.58 + 0.10 * sin(t * 0.9), sd + 11.0, t * 1.2));
	b = max(b, tongue(u, 0.74, 0.66 + 0.10 * sin(t * 0.8 + 2.0), sd + 23.0, t * 1.1));
	b *= smoothstep(0.0, 0.05, u.y) * smoothstep(0.0, 0.08, u.x) * smoothstep(1.0, 0.92, u.x);
	float heat = b * (1.15 - u.y * 0.9);
	vec3 c = mix(vec3(0.55, 0.045, 0.008), vec3(1.0, 0.30, 0.04), smoothstep(0.15, 0.60, heat));
	c = mix(c, vec3(1.0, 0.72, 0.30), smoothstep(0.62, 1.0, heat));
	ALBEDO = c * 1.15; ALPHA = b * 0.66;
}"
	mesh = _mesh
	var m := ShaderMaterial.new()
	m.shader = _shader
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	visibility_range_end = 150.0
	scale = Vector3(s, s * 1.15, s)
