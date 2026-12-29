shader_type spatial;
render_mode unshaded, fog_disabled;
// Menu gokyuzu: gun batimi gecisi, alcak gunes, suzulen bulutlar ve uc sira uzak dag.
uniform vec3 low = vec3(1.0, 0.86, 0.62);
uniform vec3 high = vec3(0.36, 0.66, 0.93);
uniform vec3 tint = vec3(0.4, 0.6, 1.0);
uniform vec3 land = vec3(0.5, 0.8, 0.4);
float hash(float n) { return fract(sin(n * 127.1) * 43758.5); }
float ridge(float x) {
	float i = floor(x);
	return mix(hash(i), hash(i + 1.0), smoothstep(0.0, 1.0, fract(x)));
}
float puff(vec2 p, vec2 c, float s) {
	vec2 d = (p - c) / s;
	float a = length(d * vec2(1.0, 1.7));
	a = min(a, length((d - vec2(0.8, 0.12)) * vec2(1.2, 1.9)));
	a = min(a, length((d + vec2(0.85, -0.14)) * vec2(1.3, 2.1)));
	return smoothstep(0.93, 0.86, max(a, step(d.y, -0.36) * 2.0));
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.5, 0.62 - UV.y);
	vec3 c = mix(low, high, smoothstep(0.04, 0.30, p.y));
	float sun = length(p - vec2(-0.075, 0.170));
	c = mix(c, vec3(1.0, 0.96, 0.82), smoothstep(0.023, 0.0218, sun));
	c += vec3(0.30, 0.22, 0.10) * smoothstep(0.20, 0.0, sun);
	for (int i = 0; i < 9; i++) {
		float f = float(i);
		vec2 q = vec2(fract(hash(f + 3.0) + TIME * (0.0012 + 0.0008 * hash(f))) * 1.7 - 0.85, 0.13 + 0.13 * hash(f + 9.0));
		float s = 0.014 + 0.016 * hash(f + 5.0);
		c = mix(c, mix(low, vec3(1.0), 0.72), puff(p, q, s) * 0.85);
		c = mix(c, mix(low, high, 0.35), puff(p, q - vec2(0.0, s * 0.30), s * 0.96) * 0.30);
	}
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float h = 0.092 - f * 0.022 + (0.040 - f * 0.010) * ridge(p.x * (17.0 + f * 9.0) + f * 11.0 + 40.0) + 0.006 * ridge(p.x * 90.0 + f * 3.0 + 90.0);
		vec3 m = mix(mix(low, high, 0.62) * 0.90, land * 0.80, 0.10 + f * 0.24);
		c = mix(c, m, smoothstep(0.0, 0.003, h - p.y));
	}
	ALBEDO = c;
}
