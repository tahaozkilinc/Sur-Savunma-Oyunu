shader_type canvas_item;
// Acilis perdesi: ates isigi, donen isinlar ve logonun cevresinde yanan halka.
uniform float t = 0.0;
uniform float ratio = 2.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.405)) * vec2(1.0, ratio) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 c = mix(vec3(0.33, 0.10, 0.05), vec3(0.07, 0.035, 0.045), smoothstep(0.0, 1.7, r));
	float on = smoothstep(0.1, 0.9, t);
	float ray = 0.5 + 0.5 * sin(a * 9.0 + t * 0.9) * sin(a * 5.0 - t * 0.5);
	c += vec3(0.50, 0.22, 0.07) * ray * on * smoothstep(1.7, 0.15, r) * 0.7;
	// Yanan halka: cevrede dolanarak tamamlanir. Dikis olmasin diye gurultu cember uzerinde okunur.
	vec2 d = p / max(r, 0.001);
	float n = noise(d * 3.2 + vec2(t * 0.6, -t * 1.7) + r * 2.0) * 0.6 + noise(d * 8.0 - vec2(t * 1.1, t * 2.4)) * 0.4;
	float edge = 0.80 + 0.07 * n;
	float ring = smoothstep(0.045, 0.0, abs(r - edge)) + smoothstep(0.30, 0.0, r - edge) * step(edge, r) * n * n * 1.5;
	float turn = fract(a / 6.2831853 + 0.25);
	ring *= smoothstep(0.0, 0.08, t * 1.35 - turn) * smoothstep(0.0, 0.12, t);
	c += ring * mix(vec3(1.0, 0.30, 0.05), vec3(1.0, 0.80, 0.36), n);
	COLOR = vec4(c, COLOR.a);
}
