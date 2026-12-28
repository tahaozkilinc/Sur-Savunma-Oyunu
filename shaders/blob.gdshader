shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;
// Yumusak daire: golge ya da isik halesi.
uniform vec4 tint = vec4(0.08, 0.16, 0.22, 0.5);
uniform float hard = 0.45;
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(1.0, hard, d);
}
