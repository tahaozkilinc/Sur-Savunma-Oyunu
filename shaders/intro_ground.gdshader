shader_type spatial;
render_mode unshaded;
// Giris sahnesi zemini: gece mavisi, fener yaninca sicak bir isik halkasi yayilir.
uniform float lit = 0.0;
varying vec2 p;

void vertex() { p = VERTEX.xz; }

void fragment() {
	float n = sin(p.x * 0.9 + sin(p.y * 0.7) * 1.3) * sin(p.y * 0.8 + sin(p.x * 0.5));
	vec3 night = mix(vec3(0.085, 0.13, 0.25), vec3(0.10, 0.16, 0.29), smoothstep(-0.2, 0.2, n));
	vec3 day = mix(vec3(0.36, 0.62, 0.27), vec3(0.42, 0.68, 0.30), smoothstep(-0.2, 0.2, n));
	float road = smoothstep(1.9, 1.6, abs(p.x + sin(p.y * 0.35) * 0.5)) * step(2.6, p.y);
	night = mix(night, vec3(0.17, 0.17, 0.28), road);
	day = mix(day, vec3(0.86, 0.68, 0.42), road);
	float d = length(p);
	vec3 c = mix(night, day, smoothstep(d - 6.0, d + 2.0, lit * 60.0));
	c += vec3(0.5, 0.28, 0.06) * exp(-d * 0.16) * lit;
	vec3 far = mix(vec3(0.078, 0.078, 0.2), vec3(1.0, 0.706, 0.396), lit);
	ALBEDO = mix(c, far, smoothstep(24.0, 60.0, d));
}
