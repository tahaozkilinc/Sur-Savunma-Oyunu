shader_type spatial;
render_mode unshaded;
// Isik kose basina hesaplanir: tek gecis, piksel maliyeti yok denecek kadar az.
// COLOR.a: 1.0 = normal, 0.8 = parlak metal, 0.5 = kendinden isikli.
// INSTANCE_CUSTOM.x = vurus parlamasi.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float sway = 0.0;
uniform vec3 sun = vec3(0.619, 0.781, 0.080);
varying vec3 v_col;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (sway > 0.0) {
		float w = sin(TIME * 1.7 + wp.x * 0.6 + wp.z * 0.35) + 0.5 * sin(TIME * 3.1 + wp.z * 0.9);
		VERTEX.x += w * sway * VERTEX.y;
	}
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float d = smoothstep(-0.35, 0.85, dot(n, sun));
	vec3 light = mix(vec3(0.60, 0.60, 0.82), vec3(1.13, 1.07, 0.95), d);
	light += vec3(0.05, 0.10, 0.03) * clamp(-n.y + 0.3, 0.0, 1.0);
	vec3 c = COLOR.rgb * light;
	float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	c += rim * vec3(0.30, 0.27, 0.20) * clamp(n.y + 0.5, 0.0, 1.0);
	float metal = step(0.6, COLOR.a) * (1.0 - step(0.9, COLOR.a));
	c += metal * pow(clamp(dot(n, normalize(sun + v)), 0.0, 1.0), 14.0) * vec3(0.75, 0.7, 0.5);
	c = mix(c, COLOR.rgb * 1.12, 1.0 - step(0.6, COLOR.a));
	v_col = mix(c, vec3(1.0), clamp(max(flash, INSTANCE_CUSTOM.x), 0.0, 1.0));
}

void fragment() {
	ALBEDO = v_col;
}
