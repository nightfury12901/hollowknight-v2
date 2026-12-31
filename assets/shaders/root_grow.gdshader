shader_type spatial;
// A root that grows: it is as long as `grow` says. It comes out of the ground coiled at the tip, unrolls as it
// lengthens, whips past its mark and settles; drawn back, it shortens into the hole it came from. The whole curve is
// worked out here from a few numbers in the mesh, so nothing ever slides up out of the floor in its finished shape.
//   CUSTOM0 = foot x, foot z, heading, length    CUSTOM1 = thickness, lean, bend, delay    UV = round, along
//   COLOR.r = how far out of the skin (thorns), COLOR.g = 1 on a thorn's tip
render_mode cull_back;
uniform vec3 bark : source_color = vec3(0.23, 0.16, 0.10);
uniform vec3 bark_hi : source_color = vec3(0.50, 0.38, 0.24);
uniform vec3 deep : source_color = vec3(0.05, 0.035, 0.03);
uniform vec3 sap : source_color = vec3(1.0, 0.45, 0.12);
uniform float moss : hint_range(0.0, 1.0) = 0.5;
uniform float vein : hint_range(0.0, 2.0) = 0.0;
uniform float cut = 0.0;            // see-through where it stands between the lens and `cut_to`
uniform vec3 cut_to = vec3(0.0);
uniform bool many = false;          // drawn as a MultiMesh: INSTANCE_CUSTOM = grow, lash, seed
instance uniform float grow = 1.0;
instance uniform float lash = 0.0;  // whipping, fresh out of the ground or struck
instance uniform float seed = 0.0;
varying vec3 at_w;
varying vec2 skin;
varying float along;
varying float fresh;
varying float tip_k;

float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }

vec3 heading(float x, float len, float G, vec4 b, float az, float sd, float lh) {
	float k = x / len;                      // along the grown root
	float e = x / max(len * G, 0.05);       // along what there is of it now
	float th = b.y + b.z * k;
	th += (1.0 - min(G, 1.0)) * 2.7 * e * e * e;                                // still rolled up at the tip
	th += lh * 0.55 * sin(TIME * 17.0 - e * 4.5 + sd * 6.0) * e;                // the whip in it
	th += 0.05 * sin(TIME * 1.7 + sd * 9.0 - e * 2.0) * e + 0.16 * sin(x * 2.1 + sd * 11.0);
	float a = az + 0.34 * sin(x * 1.5 + sd * 5.0) + lh * 0.3 * cos(TIME * 13.0 - e * 4.0 + sd * 3.0) * e;
	return vec3(sin(th) * cos(a), cos(th), sin(th) * sin(a));
}
void vertex() {
	float g = grow; float lh = lash; float sd = seed;
	if (many) { g = INSTANCE_CUSTOM.x; lh = INSTANCE_CUSTOM.y; sd = INSTANCE_CUSTOM.z; }
	float len = CUSTOM0.w;
	sd = fract(sd + CUSTOM0.z * 0.37 + CUSTOM1.x * 3.1);
	float G = clamp((g - CUSTOM1.w) / max(1.0 - CUSTOM1.w, 0.05), 0.0, 1.2);
	float s = UV.y * len * G;
	vec3 p = vec3(CUSTOM0.x, 0.0, CUSTOM0.y);
	const int N = 14;
	for (int i = 0; i < N; i++) { p += heading(s * (float(i) + 0.5) / float(N), len, G, CUSTOM1, CUSTOM0.z, sd, lh) * s / float(N); }
	vec3 T = heading(s, len, G, CUSTOM1, CUSTOM0.z, sd, lh);
	vec3 S = normalize(vec3(-sin(CUSTOM0.z), 0.0, cos(CUSTOM0.z)));
	vec3 B = normalize(cross(S, T));
	S = normalize(cross(T, B));
	float an = UV.x * TAU + UV.y * 2.6 * (sd - 0.5) * 2.0;      // the grain twists
	float r = CUSTOM1.x * (0.22 + 0.78 * smoothstep(0.0, 0.9, G)) * (pow(max(1.0 - UV.y, 0.0), 0.62) + 0.02);
	r *= 1.0 + 0.17 * sin(an * 3.0 + s * 1.3) + 0.12 * sin(s * 3.1 + sd * 20.0) + 0.5 * exp(-s * 2.2);      // ridged, knuckled, flared at the foot
	vec3 out_ = S * cos(an) + B * sin(an);
	VERTEX = p + out_ * r * (1.0 + COLOR.r * min(2.6, 0.8 / CUSTOM1.x) * smoothstep(0.3, 1.0, G)) + T * COLOR.g * CUSTOM1.x * 0.6;
	NORMAL = normalize(out_ + T * 0.25 * COLOR.g);
	TANGENT = normalize(cross(NORMAL, T));
	BINORMAL = T;
	skin = vec2(an / TAU, s);
	along = UV.y;
	tip_k = COLOR.g;
	fresh = clamp((1.0 - G) * 1.6 + lh * 0.5, 0.0, 1.0);
	at_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float ridges(vec2 q) { return abs(vn(vec2(q.x * 13.0, q.y * 1.1)) - 0.5) * 2.0 * 0.65 + abs(vn(vec2(q.x * 27.0, q.y * 3.2)) - 0.5) * 2.0 * 0.35; }
void fragment() {
	if (cut > 0.0) {
		vec3 c = CAMERA_POSITION_WORLD;
		vec3 dd = cut_to - c;
		float k = dot(at_w - c, dd) / max(dot(dd, dd), 0.01);
		if (k < 0.94) {
			float a = smoothstep(0.45, 1.25, distance(at_w, c + dd * clamp(k, 0.0, 1.0)));
			float b = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (a < 0.08 + 0.92 * b) { discard; }
		}
	}
	vec2 q = vec2(abs(fract(skin.x) * 2.0 - 1.0), skin.y);      // no seam
	float h = ridges(q);
	float hx = ridges(q + vec2(0.02, 0.0)) - h;
	float hy = ridges(q + vec2(0.0, 0.05)) - h;
	float big = vn(at_w.xz * 0.9 + at_w.y * 0.7);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 col = mix(deep, mix(bark, bark_hi, big * 0.6 + 0.4 * h), smoothstep(0.03, 0.42, h));
	col = mix(col, bark_hi * 1.25, tip_k * 0.7);
	float grown = 1.0 - fresh;
	float m = moss * grown * smoothstep(0.15, 0.75, up.y + 0.5 * big - 0.25) * smoothstep(0.25, 0.6, vn(at_w.xz * 5.0 + at_w.y * 4.0));
	col = mix(col, mix(vec3(0.05, 0.10, 0.03), vec3(0.17, 0.25, 0.07), h), m);
	col = mix(col, vec3(0.055, 0.045, 0.035), 0.75 * (1.0 - smoothstep(0.0, 0.9, skin.y)) * vn(at_w.xz * 7.0));      // earth still on it
	NORMAL = normalize(NORMAL - TANGENT * hx * 1.5 - BINORMAL * hy * 0.7);
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.45, fresh * 0.8 + 0.1);      // wet when it has just come up
	SPECULAR = 0.35;
	float line = 1.0 - smoothstep(0.0, 0.10, h);
	EMISSION = sap * line * (vein * (0.45 + 0.3 * sin(TIME * 3.0 - skin.y * 3.0)) + fresh * 1.3 * smoothstep(0.35, 1.0, along));
}
