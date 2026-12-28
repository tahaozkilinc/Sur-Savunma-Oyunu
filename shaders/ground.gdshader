shader_type spatial;
render_mode unshaded;
// Pisirilmis zemin + golge maskesi + suzulen bulut golgesi.
uniform sampler2D base_tex : repeat_disable, filter_linear_mipmap;
uniform sampler2D shadow_tex : repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 center;
uniform float extent;
varying vec2 v_uv;
varying vec2 v_cloud;
void vertex() {
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_uv = (wp - center) / extent + 0.5;
	v_cloud = wp * 0.011 + TIME * vec2(0.006, 0.003);
}
void fragment() {
	float s = 1.0 - texture(shadow_tex, v_uv).r;
	float cl = smoothstep(0.50, 0.66, texture(noise_tex, v_cloud).r);
	vec3 c = texture(base_tex, v_uv).rgb;
	ALBEDO = c * mix(vec3(1.0), vec3(0.55, 0.63, 0.76), max(s, cl * 0.26));
	vec2 e = SCREEN_UV - 0.5;
	ALBEDO *= 1.0 - vec3(0.62, 0.52, 0.38) * smoothstep(0.17, 0.5, dot(e, e));
}
