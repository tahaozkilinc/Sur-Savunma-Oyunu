#include "res://shaders/toon.gdshaderinc"
// Kahraman: kemik hareketi dogrudan burada uygulanir. Motorun kendi iskelet yolu
// (transform feedback) telefon tarayicisinda her karede ek bir gecis istiyordu.
// DETAIL tanimliysa (menu) isik piksel basina hesaplanir ve kumas, deri, orgu zirh, ahsap dokusu eklenir.
uniform vec4 bones[48];       // kemik basina 3 satir
uniform float flash = 0.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 sun = vec3(0.619, 0.781, 0.080);
#ifdef DETAIL
varying vec4 v_col;
varying vec3 v_n;
varying vec3 v_p;
varying vec3 v_rest;
varying vec3 v_rest_n;
#else
varying vec3 v_col;
#endif

vec3 pose(int i, vec4 p) {
	return vec3(dot(bones[i], p), dot(bones[i + 1], p), dot(bones[i + 2], p));
}

void vertex() {
	int a = int(UV.x + 0.5) * 3;
	int b = int(UV.y + 0.5) * 3;
	vec4 p = vec4(VERTEX, 1.0);
	vec4 q = vec4(NORMAL, 0.0);
#ifdef DETAIL
	v_rest = VERTEX;
	v_rest_n = NORMAL;
#endif
	VERTEX = mix(pose(a, p), pose(b, p), UV2.x);
	NORMAL = normalize(mix(pose(a, q), pose(b, q), UV2.x));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef DETAIL
	v_col = COLOR;
	v_n = MODEL_NORMAL_MATRIX * NORMAL;
	v_p = wp;
#else
	v_col = toon(COLOR, normalize(MODEL_NORMAL_MATRIX * NORMAL), normalize(CAMERA_POSITION_WORLD - wp), sun, flash);
#endif
}

#ifdef DETAIL
float hash3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 n = normalize(v_n);
	vec3 p = v_rest;
	vec4 col = v_col;
	float a = col.a;
	// Desenin duzlemi: yuzeyin baktigi yone gore.
	vec3 w = abs(normalize(v_rest_n));
	vec2 s = w.z > w.x ? p.xy : p.zy;
	s = w.y > max(w.x, w.z) ? p.xz : s;
	float k = 1.0;
	float shine = 0.0;
	if (a > 0.955 && a < 0.985) {
		// Kumas: dokuma iplikleri ve hafif solmus yerler.
		float weave = sin(s.x * 330.0) * sin(s.y * 330.0);
		k = 0.90 + 0.055 * weave + 0.20 * noise3(p * 7.0) * noise3(p * 23.0 + 4.0);
		k += 0.05 * noise3(p * 60.0);
	} else if (a > 0.925 && a <= 0.955) {
		// Deri: benekli, kenari asinmis.
		float g = noise3(p * 16.0);
		k = 0.80 + 0.30 * g + 0.12 * (noise3(p * 75.0) - 0.5);
		shine = 0.22;
	} else if (a > 0.895 && a <= 0.925) {
		// Orgu zirh: kaydirmali halkalar.
		vec2 q = s * 27.0;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 g = fract(q) - 0.5;
		float d = length(g);
		float rg = smoothstep(0.50, 0.40, d) * smoothstep(0.16, 0.27, d);
		k = 0.42 + 0.78 * rg * (1.0 + 0.5 * g.y);
		shine = 0.55 * rg;
	} else if (a > 0.84 && a <= 0.895) {
		// Ahsap: damarlar.
		float g = noise3(vec3(s.x * 70.0, s.y * 7.0, 2.0));
		k = 0.80 + 0.34 * g - 0.12 * step(0.72, noise3(vec3(s.x * 38.0, s.y * 3.0, 9.0)));
	} else if (a > 0.6 && a <= 0.84) {
		// Dovme metal: cekic izleri ve ince cizikler.
		float g = noise3(p * 19.0);
		k = 0.90 + 0.16 * g + 0.05 * noise3(vec3(s.x * 160.0, s.y * 14.0, 1.0));
		n = normalize(n + (vec3(noise3(p * 22.0), noise3(p * 22.0 + 7.0), noise3(p * 22.0 + 13.0)) - 0.5) * 0.22);
	}
	vec3 v = normalize(CAMERA_POSITION_WORLD - v_p);
	col.rgb *= k;
	vec3 c = toon(col, n, v, sun, flash);
	// Gokten ve yerden yansiyan isik metali canlandirir.
	if (a > 0.6 && a <= 0.84) {
		float up = reflect(-v, n).y;
		c = mix(c, c * mix(vec3(0.62, 0.58, 0.56), vec3(1.22, 1.26, 1.32), smoothstep(-0.25, 0.45, up)), 0.55);
	}
	c += shine * pow(clamp(dot(n, normalize(sun + v)), 0.0, 1.0), 18.0) * vec3(0.8, 0.75, 0.65);
	ALBEDO = c * tint;
}
#else
void fragment() {
	ALBEDO = v_col * tint;
}
#endif
