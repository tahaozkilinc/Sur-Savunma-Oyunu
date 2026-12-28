shader_type spatial;
render_mode unshaded, depth_draw_never, blend_add;
// Yumusak daire: golge ya da isik halesi.
varying vec3 v_c;
uniform vec4 tint = vec4(1.0, 0.78, 0.35, 0.55);

void vertex() { v_c = COLOR.rgb; }
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = v_c;
	ALPHA = tint.a * pow(max(1.0 - d, 0.0), 1.8);
}
