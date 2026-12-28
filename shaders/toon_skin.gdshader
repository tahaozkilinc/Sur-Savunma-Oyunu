shader_type spatial;
render_mode unshaded;
#include "res://shaders/toon.gdshaderinc"
// Kahraman: kemik hareketi dogrudan burada uygulanir. Motorun kendi iskelet yolu
// (transform feedback) telefon tarayicisinda her karede ek bir gecis istiyordu.
uniform vec4 bones[48];       // kemik basina 3 satir
uniform float flash = 0.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 sun = vec3(0.619, 0.781, 0.080);
varying vec3 v_col;

vec3 pose(int i, vec4 p) {
	return vec3(dot(bones[i], p), dot(bones[i + 1], p), dot(bones[i + 2], p));
}

void vertex() {
	int a = int(UV.x + 0.5) * 3;
	int b = int(UV.y + 0.5) * 3;
	vec4 p = vec4(VERTEX, 1.0);
	vec4 q = vec4(NORMAL, 0.0);
	VERTEX = mix(pose(a, p), pose(b, p), UV2.x);
	NORMAL = normalize(mix(pose(a, q), pose(b, q), UV2.x));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = toon(COLOR, normalize(MODEL_NORMAL_MATRIX * NORMAL), normalize(CAMERA_POSITION_WORLD - wp), sun, flash);
}

void fragment() {
	ALBEDO = v_col * tint;
}
