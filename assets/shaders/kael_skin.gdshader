shader_type spatial;
render_mode cull_back;

// Procedural "skin" for the single static Kael mesh (dark knight 3d model.glb has no skeleton).
// All deformation is driven by smooth vertex weights computed from the mesh-space position,
// so nothing here needs bones. Mesh space = raw GLB space: model is 1.0 tall, feet at y = 0,
// the model FACES +Z, and side "A" is the +X half, side "B" the -X half.
// (In the game the GLB node is rotated by PI, so side B ends up on Kael's right = sword side.)
//
// Everything in the "animation inputs" block is set from _animate_kael() in pixel_ascii_game.gd,
// already eased there with lerp(.., 1 - exp(-delta * k)). The shader itself never snaps.
//
// Angle convention used for every swing input: POSITIVE = limb moves toward the model's front (+Z).

// ---- surface ---------------------------------------------------------------------------------
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.6;
uniform float body_saturation : hint_range(0.0, 1.0) = 0.72;
uniform float albedo_gain : hint_range(0.5, 6.0) = 1.15;
uniform float albedo_max : hint_range(0.1, 1.0) = 0.48;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.72;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.28;
uniform vec3 armor_tint : source_color = vec3(0.16, 0.19, 0.26);
uniform vec3 cloak_tint : source_color = vec3(0.31, 0.035, 0.095);
uniform vec3 skin_tint : source_color = vec3(0.72, 0.40, 0.27);
uniform vec3 hair_tint : source_color = vec3(0.045, 0.025, 0.055);
uniform float cloak_saturation : hint_range(0.0, 1.0) = 0.72;

// ---- tiny ice-blue glints (head, hands, hem) -------------------------------------------------
uniform vec3 glint_color : source_color = vec3(0.58, 0.18, 0.88);
uniform float glint_energy : hint_range(0.0, 4.0) = 0.55;
uniform float glint_amount : hint_range(0.0, 0.2) = 0.018;
uniform float glint_density = 95.0;
uniform float head_glow : hint_range(0.0, 1.0) = 0.03;

// ---- animation inputs (eased in GDScript) ----------------------------------------------------
uniform float time_s = 0.0;
uniform float walk_phase = 0.0;
uniform float leg_swing = 0.0;        // rad, amplitude of the hip swing
uniform float arm_swing = 0.0;        // rad, amplitude of the walking arm swing
uniform float arm_walk_scale_a = 1.0; // 0..1, fades the walking swing out of one arm (guard pose etc.)
uniform float arm_walk_scale_b = 1.0;
uniform float arm_pitch_a = 0.0;      // rad, action offset added to arm A (+ = forward)
uniform float arm_pitch_b = 0.0;      // rad, action offset added to arm B (sword arm)
uniform float arm_splay_a = 0.0;      // rad, arm pushed outwards
uniform float arm_splay_b = 0.0;
uniform float foot_lift = 0.0;        // model units, lift of the swinging foot
uniform float bob = 0.0;              // model units, whole-body vertical offset
uniform float lean = 0.0;             // rad, forward lean about the feet
uniform float breath = 0.0;           // idle breathing amplitude (chest scale)
uniform vec2 hem_trail = vec2(0.0);   // model units, XZ offset the cloak hem trails by (already opposite to motion)
uniform float hem_flutter = 0.0;      // model units, flutter amplitude
uniform float hem_walk_sway = 0.0;    // model units, extra swish locked to the stride

// ---- pivots / region limits (mesh space, see @export vars in pixel_ascii_game.gd) -----------
uniform float center_x = 0.01;        // body centre line (legs split here)
uniform float hip_y = 0.33;           // hip pivot height
uniform float hip_z = 0.10;
uniform float leg_split = 0.06;      // half-width of the zone around the centre line where the robe front stays still
uniform float shoulder_y = 0.74;      // shoulder pivot height
uniform float shoulder_x = 0.17;      // shoulder distance from the centre line
uniform float shoulder_z = 0.09;
uniform float arm_split_x = 0.15;     // |x - centre| beyond which vertices count as arm
uniform float cloak_top_y = 0.55;     // cloak weight fades to zero at this height

// Combat legs (attack_data.gd POSES): x = hip pitch (+ forward), y = knee bend, z = splay. A = left, B = right.
uniform vec3 leg_pose_a = vec3(0.0);
uniform vec3 leg_pose_b = vec3(0.0);
uniform vec2 gait_dir = vec2(0.0, 1.0);  // which way the stride goes: x = sideways, y = forward (-1 backs up)
uniform vec4 aura = vec4(0.0);            // rim light over the whole figure: colour, strength

varying vec3 mpos;                     // undeformed mesh-space position for the fragment masks

mat3 rot_x(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

mat3 rot_z(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0));
}

// 1 below a, 0 above b (a < b), smooth in between.
float fall(float a, float b, float x) {
	return 1.0 - smoothstep(a, b, x);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	vec3 p0 = VERTEX;
	mpos = p0;
	vec3 p = p0;
	vec3 n = NORMAL;
	vec3 tg = TANGENT;
	vec3 bn = BINORMAL;

	float dx = p0.x - center_x;
	float side_a = smoothstep(-0.045, 0.045, dx);          // 1 on the +X half, 0 on the -X half

	// --- region weights (all smooth) ---
	float back = 1.0 - smoothstep(-0.10, -0.02, p0.z);       // trailing cloak behind the body
	float side_out = smoothstep(0.15, 0.22, abs(dx)) * smoothstep(0.12, 0.26, p0.y); // cloak hanging off the flanks, not the boots
	float cloak_w = max(back, side_out) * fall(0.25, cloak_top_y, p0.y);

	float leg_w = fall(hip_y - 0.05, hip_y + 0.08, p0.y) * (1.0 - max(back, side_out));
	float arm_w = smoothstep(0.40, 0.55, p0.y) * fall(shoulder_y - 0.03, shoulder_y + 0.06, p0.y)
			* smoothstep(arm_split_x - 0.025, arm_split_x + 0.025, abs(dx)) * (1.0 - cloak_w * 0.6);

	// --- LEGS: hip pivot, alternate swing, small foot lift ---
	float ls = sin(walk_phase);
	float lc = cos(walk_phase);
	float leg_sgn = smoothstep(-leg_split, leg_split, dx) * 2.0 - 1.0; // -1 on side B, +1 on side A, 0 on the centre line
	float leg_f = leg_sgn * ls * leg_swing * leg_w;                  // forward angle
	// Combat pose: bend the knee, keep the sole level, then swing the whole leg from the hip.
	vec3 lp = mix(leg_pose_b, leg_pose_a, leg_sgn * 0.5 + 0.5) * abs(leg_sgn);
	if (dot(abs(lp), vec3(1.0)) > 0.001) {
		float knee_w = fall(0.13, 0.22, p0.y) * leg_w;
		float ankle_w = fall(0.035, 0.075, p0.y) * leg_w;
		vec3 ankle = vec3(p0.x, 0.05, hip_z);
		mat3 rf = rot_x((lp.x - lp.y) * ankle_w);
		mat3 rk = rot_x(lp.y * knee_w);
		vec3 knee = vec3(p0.x, 0.18, hip_z + 0.01);
		mat3 rh = rot_z(lp.z * leg_sgn * leg_w) * rot_x(-lp.x * leg_w);
		vec3 hp = vec3(center_x + sign(dx) * 0.06, hip_y, hip_z);
		p = ankle + rf * (p - ankle);
		p = knee + rk * (p - knee);
		p = hp + rh * (p - hp);
		mat3 rr = rh * rk * rf;
		n = rr * n;
		tg = rr * tg;
		bn = rr * bn;
	}
	mat3 rl = rot_z(leg_f * gait_dir.x * 0.7) * rot_x(-leg_f * gait_dir.y);
	vec3 hip = vec3(center_x, hip_y, hip_z);
	p = hip + rl * (p - hip);
	n = rl * n;
	tg = rl * tg;
	bn = rl * bn;
	float lift = (leg_sgn > 0.0 ? max(lc, 0.0) : max(-lc, 0.0)) * abs(leg_sgn);
	p.y += lift * foot_lift * leg_w * fall(0.0, 0.28, p0.y);

	// --- ARMS: shoulder pivot, opposite to the legs on the same side ---
	float arm_f_a = -ls * arm_swing * arm_walk_scale_a + arm_pitch_a;
	float arm_f_b = ls * arm_swing * arm_walk_scale_b + arm_pitch_b;
	float arm_f = mix(arm_f_b, arm_f_a, side_a) * arm_w;
	float splay = mix(-arm_splay_b, arm_splay_a, side_a) * arm_w;
	mat3 ra = rot_z(splay) * rot_x(-arm_f);
	float sx = mix(-shoulder_x, shoulder_x, side_a) + center_x;
	vec3 sh = vec3(sx, shoulder_y, shoulder_z);
	p = sh + ra * (p - sh);
	n = ra * n;
	tg = ra * tg;
	bn = ra * bn;

	// --- CLOAK / ROBE HEM: trails behind the motion, flutters at idle ---
	float hem_w = cloak_w * (0.25 + 0.75 * fall(0.12, cloak_top_y, p0.y));
	float ph = p0.y * 22.0 + p0.x * 9.0 + p0.z * 7.0;
	float fl = sin(time_s * 3.1 + ph) * 0.6 + sin(time_s * 5.3 + ph * 1.7) * 0.4;
	vec2 off = hem_trail * hem_w;
	off.x += fl * hem_flutter * hem_w;
	off.y += sin(time_s * 2.3 + ph * 0.7) * hem_flutter * 0.8 * hem_w;
	off += vec2(0.35, 1.0) * sin(walk_phase + p0.x * 12.0) * hem_walk_sway * hem_w;
	p.xz += off;
	p.y -= length(off) * 0.25 * hem_w;                                  // hem drags down a touch as it swings out

	// --- BODY: idle breathing in the chest/shoulders ---
	float chest = smoothstep(0.38, 0.62, p0.y) * fall(0.74, 0.95, p0.y);
	float br = sin(time_s * 1.9) * breath;
	p.x += dx * br * chest * 2.0;
	p.z += (p0.z - hip_z) * br * chest * 2.0;
	p.y += br * 0.5 * smoothstep(0.45, 0.8, p0.y);

	// --- BODY: forward lean about the feet, then bob ---
	mat3 rb = rot_x(lean);
	vec3 feet = vec3(center_x, 0.0, hip_z);
	p = feet + rb * (p - feet);
	n = rb * n;
	tg = rb * tg;
	bn = rb * bn;
	p.y += bob;

	VERTEX = p;
	NORMAL = normalize(n);
	if (dot(tg, tg) > 0.0001 && dot(bn, bn) > 0.0001) { // meshes without tangents keep the engine defaults
		TANGENT = normalize(tg);
		BINORMAL = normalize(bn);
	}
}

// Overhaul: the modelled hood is clipped away above this height; the sculpted head, hair and cowl
// (kael_v2_parts.glb) take its place. 9 = keep the hood.
uniform float hood_cut = 9.0;

void fragment() {
	if (mpos.y > hood_cut) { discard; }
	vec4 tex = texture(albedo_tex, UV);
	float l = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float dx = mpos.x - center_x;
	float back = 1.0 - smoothstep(-0.10, -0.015, mpos.z);
	float side_cloak = smoothstep(0.15, 0.23, abs(dx)) * smoothstep(0.14, 0.28, mpos.y);
	float cloak = max(back, side_cloak) * fall(0.22, cloak_top_y, mpos.y);
	float head = smoothstep(0.72, 0.80, mpos.y);
	float face = head * smoothstep(0.10, 0.18, mpos.z) * (1.0 - smoothstep(0.09, 0.16, abs(dx)));
	float hair = head * smoothstep(0.84, 0.92, mpos.y);
	vec3 armor = mix(armor_tint, tex.rgb, 0.22) * (0.72 + l * 0.40);
	vec3 cloth = mix(cloak_tint, tex.rgb, 0.20) * (0.78 + l * 0.32);
	vec3 skin = mix(skin_tint, tex.rgb, 0.30) * (0.75 + l * 0.30);
	vec3 c = mix(armor, cloth, cloak);
	c = mix(c, skin, face * 0.86);
	c = mix(c, hair_tint * (0.65 + l * 0.28), hair);
	ALBEDO = min(c * albedo_gain, vec3(albedo_max));
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;

	// Tiny ice-blue glints only where the reference has them: hood opening, hands, hem edge.
	float head_m = smoothstep(0.84, 0.90, mpos.y) * smoothstep(0.04, 0.11, mpos.z) * (1.0 - smoothstep(0.07, 0.12, abs(dx)));
	float hand_m = smoothstep(arm_split_x + 0.02, arm_split_x + 0.06, abs(dx)) * smoothstep(0.46, 0.50, mpos.y) * fall(0.60, 0.66, mpos.y);
	float hem_m = fall(0.18, 0.34, mpos.y) * (1.0 - smoothstep(-0.08, -0.03, mpos.z)) ;
	float mask = max(head_m, max(hand_m, hem_m));
	float rnd = hash12(floor(UV * glint_density));
	float spark = step(1.0 - glint_amount, rnd);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float lick = 0.65 + 0.35 * sin(mpos.y * 38.0 - time_s * 14.0 + mpos.x * 21.0);
	EMISSION = glint_color * (spark * mask * glint_energy + head_m * head_glow) + aura.rgb * aura.a * rim * lick;
}
