shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, depth_draw_never, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sand : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 sand_b : source_color = vec3(0.88, 0.7, 0.47);
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float n = texture(noise_tex, wp * 0.11).r - 0.5;
	float e = 1.0 - abs(UV.x * 2.0 - 1.0) + n * 0.35;
	e = min(e, UV.y + n * 0.2);
	ALBEDO = mix(sand_b, sand, smoothstep(0.2, 0.5, e));
	ROUGHNESS = 1.0;
	ALPHA = smoothstep(0.10, 0.17, e);
}
