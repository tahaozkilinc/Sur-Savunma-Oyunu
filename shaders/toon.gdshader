shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Vertex rengini kullanan ortak malzeme. INSTANCE_CUSTOM.x = vurus parlamasi.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float glow = 0.0;
varying float v_flash;

void vertex() {
	v_flash = INSTANCE_CUSTOM.x;
}

void fragment() {
	float f = clamp(max(flash, v_flash), 0.0, 1.0);
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c, vec3(1.0), f);
	ROUGHNESS = 1.0;
	// Alfa kanali 0.5 alti olan parcalar kendinden isikli (fener, alev).
	float lit = 1.0 - step(0.6, COLOR.a);
	EMISSION = c * (lit * 0.9 + glow) + vec3(f * 0.5);
}
