shader_type spatial;
render_mode unshaded, cull_disabled;
// Modeli gunes yonunde yere yatirir; golge maskesi icin.
#include "res://shaders/terrain.gdshaderinc"
const vec2 CAST = vec2(-1.05, 0.34); // 1 m yukseklik basina golge kaymasi
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.xz += CAST * max(w.y - ground_y(w.xz), 0.0);
	w.y = 0.5;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() { ALBEDO = vec3(0.0); }
