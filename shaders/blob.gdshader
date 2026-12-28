shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;
// Yumusak daire: golge ya da isik halesi.
#include "res://shaders/terrain.gdshaderinc"
uniform vec4 tint = vec4(0.08, 0.16, 0.22, 0.5);
uniform float hard = 0.45;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y += ground_y(w.xz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(1.0, hard, d);
}
