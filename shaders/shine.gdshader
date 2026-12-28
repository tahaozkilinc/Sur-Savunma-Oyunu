shader_type canvas_item;
// Savas dugmesinin uzerinden ara ara gecen parilti.
void fragment() {
	float x = UV.x + UV.y * 0.12;
	float p = fract(TIME * 0.3) * 3.2 - 0.4;
	COLOR = vec4(1.0, 1.0, 1.0, 0.42 * smoothstep(0.09, 0.0, abs(x - p)));
}
