shader_type spatial;
render_mode unshaded;
#include "res://shaders/toon.gdshaderinc"
// Isik kose basina hesaplanir: tek gecis, piksel maliyeti yok denecek kadar az.
// INSTANCE_CUSTOM (kalabalik askerler): x = vurus parlamasi, y = yuruyus evresi, z = hamle, w = 1.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float sway = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float cap = 0.0;   // yukari bakan yuzeylerde kar
uniform vec3 sun = vec3(0.619, 0.781, 0.080);
varying vec3 v_col;

void vertex() {
	if (INSTANCE_CUSTOM.w > 0.5) {
		// Yuruyus ve hamle hareketi ekran kartinda yapilir, islemci yorulmaz.
		float s = sin(INSTANCE_CUSTOM.y);
		float hit = sin(INSTANCE_CUSTOM.z * 3.14159);
		float sq = 1.0 + INSTANCE_CUSTOM.x * 0.16;
		VERTEX *= vec3(sq, 2.0 - sq, sq);
		float a = 0.08 + hit * 0.5;
		mat2 rx = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		float b = s * 0.13;
		mat2 rz = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b)));
		VERTEX.yz = rx * VERTEX.yz;
		VERTEX.xy = rz * VERTEX.xy;
		NORMAL.yz = rx * NORMAL.yz;
		NORMAL.xy = rz * NORMAL.xy;
		VERTEX.y += abs(s) * 0.11;
		VERTEX.z += hit * 0.3;
	}
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (sway > 0.0) {
		float w = sin(TIME * 1.7 + wp.x * 0.6 + wp.z * 0.35) + 0.5 * sin(TIME * 3.1 + wp.z * 0.9);
		VERTEX.x += w * sway * VERTEX.y;
	}
	vec4 base = COLOR;
	if (base.a > 0.6) {
		base.rgb *= tint;
		base.rgb = mix(base.rgb, vec3(0.93, 0.97, 1.0), cap * smoothstep(0.25, 0.7, n.y));
	}
	v_col = toon(base, n, normalize(CAMERA_POSITION_WORLD - wp), sun, max(flash, INSTANCE_CUSTOM.x));
}

void fragment() {
	ALBEDO = v_col;
}
