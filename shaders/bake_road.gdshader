shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Toprak yol: koyu kenar, acik orta, teker izi, cakil. Zemin dokusuna pisirilir.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float n = texture(noise_tex, wp * 0.11).r - 0.5;
	float f = texture(noise_tex, wp * 0.45).r - 0.5;
	float x = abs(UV.x * 2.0 - 1.0);
	float e = min(1.0 - x + n * 0.42 + f * 0.14, UV.y + n * 0.25);
	vec3 c = mix(vec3(0.70, 0.53, 0.35), vec3(0.88, 0.72, 0.50), smoothstep(0.20, 0.27, e));
	c = mix(c, vec3(0.95, 0.81, 0.59), smoothstep(0.46, 0.56, e + f * 0.2));
	float rut = smoothstep(0.09, 0.03, abs(x - 0.34 + n * 0.15));
	c = mix(c, vec3(0.80, 0.64, 0.44), rut * 0.55);
	vec2 q = wp * 2.3;
	vec2 id = floor(q);
	vec2 g = fract(q) - 0.5 - (vec2(hash(id), hash(id + 7.0)) - 0.5) * 0.6;
	float r = 0.06 + hash(id + 2.0) * 0.12;
	float on = step(0.80, hash(id + 3.0));
	c = mix(c, vec3(0.62, 0.50, 0.38), on * smoothstep(r + 0.03, r, length(g - vec2(-0.03, 0.03))));
	c = mix(c, vec3(0.93, 0.86, 0.74), on * smoothstep(r + 0.02, r - 0.02, length(g)));
	// Yolun cime dustugu koyu dudak.
	c = mix(vec3(0.27, 0.50, 0.26), c, smoothstep(0.10, 0.15, e));
	ALBEDO = c;
	ALPHA = smoothstep(0.06, 0.09, e);
}
