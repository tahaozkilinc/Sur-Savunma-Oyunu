shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque;
uniform vec3 tint : source_color = vec3(0.75, 0.92, 1.0);
uniform float alpha = 0.45;
void fragment() {
	float l = 0.65 + 0.35 * NORMAL.y;
	ALBEDO = mix(tint, COLOR.rgb, 0.45) * l;
	ALPHA = alpha;
}
