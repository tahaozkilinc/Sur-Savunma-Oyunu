shader_type spatial;
render_mode unshaded;
// Pisirilmis zemin + golge maskesi + suzulen bulut golgesi.
uniform sampler2D base_tex : repeat_disable, filter_linear_mipmap;
uniform sampler2D shadow_tex : repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 center;
uniform float extent;
varying vec3 v_slope;   // x: gunes payi, z: yukseklik
varying vec2 v_uv;
varying vec2 v_cloud;
void vertex() {
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 n = normalize(NORMAL);
	v_slope = vec3(dot(n, vec3(0.619, 0.781, 0.080)) / 0.781, 1.0 - n.y, VERTEX.y);
	v_uv = (wp - center) / extent + 0.5;
	v_cloud = wp * 0.011 + TIME * vec2(0.006, 0.003);
}
void fragment() {
	float s = 1.0 - texture(shadow_tex, v_uv).r;
	float cl = smoothstep(0.50, 0.66, texture(noise_tex, v_cloud).r);
	vec3 c = texture(base_tex, v_uv).rgb;
	// Yumusak tepe: gunese bakan yuz sicak ve aydinlik, arka yuz serin ve koyu; yukseldikce hafif acilir.
	float l = v_slope.x - 1.0;
	c *= 1.0 + clamp(l, -0.42, 0.34) * 0.95;
	c = mix(c, c * vec3(0.86, 0.95, 1.10), smoothstep(0.02, 0.35, -l) * 0.7);
	c *= 0.95 + 0.022 * clamp(v_slope.z, 0.0, 6.0);
	ALBEDO = c * mix(vec3(1.0), vec3(0.55, 0.63, 0.76), max(s, cl * 0.26));
	vec2 e = SCREEN_UV - 0.5;
	ALBEDO *= 1.0 - vec3(0.62, 0.52, 0.38) * smoothstep(0.17, 0.5, dot(e, e));
}
