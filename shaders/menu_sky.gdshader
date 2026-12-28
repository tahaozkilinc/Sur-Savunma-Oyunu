shader_type spatial;
render_mode unshaded, fog_disabled;
// Menu gokyuzu: gun batimina donen gecis ve kahramanin arkasindan suzulen isik demetleri.
uniform vec3 low = vec3(1.0, 0.86, 0.62);
uniform vec3 high = vec3(0.36, 0.66, 0.93);
uniform vec3 tint = vec3(0.4, 0.6, 1.0);
void fragment() {
	vec2 p = UV - vec2(0.5, 0.62);
	vec3 c = mix(low, high, smoothstep(0.02, 0.42, -p.y));
	float a = atan(p.y, p.x * 1.0);
	float rays = smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(a * 14.0 + TIME * 0.25));
	c += rays * 0.13 * smoothstep(0.5, 0.0, length(p)) * mix(vec3(1.0), tint, 0.5);
	ALBEDO = c;
}
