shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 grass_a : source_color = vec3(0.34, 0.62, 0.33);
uniform vec3 grass_b : source_color = vec3(0.27, 0.55, 0.31);
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float n = texture(noise_tex, wp * 0.028).r;
	float m = texture(noise_tex, wp * 0.15 + 0.3).r;
	float t = smoothstep(0.38, 0.62, n * 0.75 + m * 0.25);
	ALBEDO = mix(grass_a, grass_b, t);
	ROUGHNESS = 1.0;
}
