shader_type spatial;
render_mode unshaded;
// Pisirilmis zemin + golge maskesi + suzulen bulut golgesi.
uniform sampler2D base_tex : repeat_disable, filter_linear_mipmap;
uniform sampler2D shadow_tex : repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 center;
uniform float extent;
uniform vec3 rock = vec3(0.6, 0.5, 0.4);
varying vec3 v_slope;   // x: gunes payi, y: diklik, z: yukseklik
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
	// Yamac: gunese donuk yuz aydinlik, dik yerler katman katman kaya.
	float f = texture(noise_tex, v_cloud * 14.0).r - 0.5;
	float d = v_slope.y + f * 0.09;
	float steep = smoothstep(0.125, 0.14, d);
	float lay = fract(v_slope.z * 1.15 + f * 0.9);
	float band = 0.80 + 0.16 * step(0.33, lay) + 0.14 * step(0.7, lay);
	// Kayanin ust kenarinda acik renkli cim dudagi, altinda koyu cizgi.
	c = mix(c, c * 1.22, smoothstep(0.075, 0.10, d) * (1.0 - steep));
	c = mix(c, rock * mix(0.62, band, smoothstep(0.14, 0.165, d)), steep);
	c *= clamp(0.34 + 0.66 * v_slope.x, 0.70, 1.2) * (0.92 + 0.035 * clamp(v_slope.z, 0.0, 6.0));
	ALBEDO = c * mix(vec3(1.0), vec3(0.55, 0.63, 0.76), max(s, cl * 0.26));
	vec2 e = SCREEN_UV - 0.5;
	ALBEDO *= 1.0 - vec3(0.62, 0.52, 0.38) * smoothstep(0.17, 0.5, dot(e, e));
}
