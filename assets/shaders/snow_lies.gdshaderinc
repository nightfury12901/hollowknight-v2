// Snow that lies on whatever looks up (Frostbound Expanse). Needs aeth_common. Returns the cover, 0..1.
float snow_cover(vec3 p, vec3 n, float amount, float mid_) {
	float rag = (vn(p.xz * 0.45) - 0.5) * 0.22 + (vn(p.xz * 2.3 + p.y) - 0.5) * 0.20 + (mid_ - 0.5) * 0.25;
	return smoothstep(0.50, 0.66, n.y + rag) * amount;
}
// Rime blown on to the windward side, thickest near ledges and corners.
float rime(vec3 p, vec3 n, float along) {
	float wind = clamp(dot(n, normalize(vec3(-0.5, 0.25, -0.75))), 0.0, 1.0);
	return smoothstep(0.56, 0.82, fbm(vec2(along * 0.9, p.y * 0.35)) + wind * 0.20 - 0.05) * (0.35 + 0.65 * wind);
}
vec3 snow_tone(vec3 p) {
	float d = fbm(p.xz * vec2(0.16, 0.34) + 3.0);
	vec3 c = mix(vec3(0.46, 0.56, 0.70), vec3(0.80, 0.85, 0.91), smoothstep(0.25, 0.70, d));
	return c * (0.93 + 0.14 * vn(p.xz * 14.0));
}
