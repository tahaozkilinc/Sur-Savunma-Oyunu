// Arazi yuksekligi: World'un hazirladigi doku, 1 m araliklarla.
uniform sampler2D height_tex : repeat_disable, filter_linear;
float ground_y(vec2 p) {
	return textureLod(height_tex, ((p - vec2(0.0, 8.0)) / 76.0 + 0.5) * (76.0 / 77.0) + 0.5 / 77.0, 0.0).r;
}
