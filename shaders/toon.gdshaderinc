// Ortak isik hesabi. COLOR.a: 1.0 = normal, 0.8 = parlak metal, 0.85-0.99 = kumas, deri, ahsap (hero), 0.5 = kendinden isikli.
vec3 toon(vec4 col, vec3 n, vec3 v, vec3 sun, float flash) {
	float d = smoothstep(-0.35, 0.85, dot(n, sun));
	vec3 light = mix(vec3(0.60, 0.60, 0.82), vec3(1.13, 1.07, 0.95), d);
	light += vec3(0.05, 0.10, 0.03) * clamp(-n.y + 0.3, 0.0, 1.0);
	vec3 c = col.rgb * light;
	float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	c += rim * vec3(0.30, 0.27, 0.20) * clamp(n.y + 0.5, 0.0, 1.0);
	float metal = step(0.6, col.a) * (1.0 - step(0.84, col.a));
	c += metal * pow(clamp(dot(n, normalize(sun + v)), 0.0, 1.0), 14.0) * vec3(0.75, 0.7, 0.5);
	c = mix(c, col.rgb * 1.12, 1.0 - step(0.6, col.a));
	return mix(c, vec3(1.0), clamp(flash, 0.0, 1.0));
}
