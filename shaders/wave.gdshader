shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Yere yatik efekt: genisleyen halka ya da kilic yayi.
#include "res://shaders/terrain.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform float t = 0.0;
uniform float arc = 6.4;      // radyan; tam daire icin > 2*PI
uniform float slash = 0.0;    // 1: kilic yayi, 0: halka
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (slash < 0.5) { w.y += ground_y(w.xz); }
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = atan(p.x, p.y);
	float ring = smoothstep(t - 0.28, t, d) * smoothstep(t + 0.03, t - 0.02, d) * (1.0 - t * t);
	float edge = arc * 0.5;
	float head = mix(-edge, edge, min(t * 1.6, 1.0));
	float sweep = smoothstep(head - 1.5, head, a) * step(a, head) * step(-edge, a);
	sweep = arc > 6.3 ? smoothstep(0.0, 1.0, fract((a + 3.1416) / 6.2832 - t * 2.0)) : sweep;
	float blade = sweep * smoothstep(0.35, 0.95, d) * smoothstep(1.0, 0.96, d) * smoothstep(1.0, 0.6, t);
	ALBEDO = tint.rgb;
	ALPHA = clamp(mix(ring, blade, slash), 0.0, 1.0) * tint.a;
}
