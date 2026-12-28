shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;
// Patron darbesinin menzilini gosteren kizil halka.
#include "res://shaders/terrain.gdshaderinc"
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y += ground_y(w.xz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float ring = smoothstep(0.86, 0.92, d) * smoothstep(1.0, 0.96, d);
	ALBEDO = vec3(1.0, 0.27, 0.16);
	ALPHA = max(ring * 0.95, 0.28 * smoothstep(1.0, 0.98, d) * (0.5 + 0.5 * d));
}
