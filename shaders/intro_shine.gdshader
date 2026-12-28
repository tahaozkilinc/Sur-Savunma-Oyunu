shader_type canvas_item;
// Logo parcalari: donerken kararma ve ustunden gecen egik isik.
uniform float dark = 0.0;
uniform float sweep = -1.0;

void fragment() {
	vec4 c = COLOR;
	c.rgb *= 1.0 - dark;
	float x = UV.x + (0.5 - UV.y) * 0.35;
	c.rgb += c.rgb * 1.3 * smoothstep(0.10, 0.0, abs(x - (sweep * 1.6 - 0.3)));
	COLOR = c;
}
