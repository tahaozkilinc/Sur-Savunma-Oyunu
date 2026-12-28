shader_type spatial;
render_mode unshaded;
// Yalnizca acilista bir kez, zemin dokusuna pisirilir. Agir olmasi sorun degil.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float n = texture(noise_tex, wp * 0.024).r;
	float m = texture(noise_tex, wp * 0.09 + 0.37).r;
	float f = texture(noise_tex, wp * 0.5 + 0.11).r;
	vec3 c = mix(vec3(0.42, 0.73, 0.35), vec3(0.48, 0.79, 0.37), smoothstep(0.36, 0.42, n * 0.7 + m * 0.3));
	c = mix(c, vec3(0.56, 0.84, 0.41), smoothstep(0.55, 0.60, n * 0.6 + m * 0.4));
	c = mix(c, vec3(0.36, 0.67, 0.35), smoothstep(0.60, 0.66, texture(noise_tex, wp * 0.05 + 0.7).r));
	c *= 0.95 + 0.10 * f;
	// Firca darbesi gibi kucuk ot izleri.
	for (int i = 0; i < 2; i++) {
		vec2 q = wp * (1.7 + float(i) * 0.9) + float(i) * 13.0;
		vec2 id = floor(q);
		vec2 g = fract(q) - 0.5 - (vec2(hash(id), hash(id + 7.0)) - 0.5) * 0.5;
		float on = step(0.62, hash(id + 3.0));
		float blade = smoothstep(0.05, 0.02, abs(g.x - g.y * 0.35)) * smoothstep(0.2, 0.05, abs(g.y));
		blade = max(blade, smoothstep(0.05, 0.02, abs(g.x + 0.09 + g.y * 0.4)) * smoothstep(0.14, 0.04, abs(g.y)));
		c = mix(c, c * (hash(id + 5.0) > 0.45 ? 1.16 : 0.84), blade * on);
	}
	ALBEDO = c;
}
