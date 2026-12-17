shader_type sky;
// Céu de fim de tarde com nuvens suaves geradas por ruído.
uniform vec3 topo : source_color = vec3(0.16, 0.36, 0.68);
uniform vec3 horizonte : source_color = vec3(0.95, 0.76, 0.58);
uniform vec3 chao : source_color = vec3(0.36, 0.34, 0.36);
uniform vec3 nuvem : source_color = vec3(1.0, 0.93, 0.86);
uniform float cobertura = 0.5;
uniform float estrelas = 0.0;
uniform float disco = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * n(p); p *= 2.1; a *= 0.5; } return s; }
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(horizonte, topo, pow(clamp(y, 0.0, 1.0), 0.45));
	if (y < 0.0) { c = mix(horizonte, chao, clamp(-y * 6.0, 0.0, 1.0)); }
	float sol = 0.0;
	if (LIGHT0_ENABLED) { sol = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0); }
	if (estrelas > 0.01 && y > 0.0) {
		vec3 g = floor(EYEDIR * 130.0);
		float e = fract(sin(dot(g, vec3(12.99, 78.23, 37.72))) * 43758.5);
		c += vec3(0.8, 0.88, 1.0) * step(0.9965, e) * smoothstep(0.0, 0.3, y) * estrelas * (0.4 + 0.6 * fract(e * 971.0));
	}
	if (y > 0.02) {
		vec2 uv = EYEDIR.xz / (y + 0.12) * 1.1;
		float d = smoothstep(1.0 - cobertura, 1.15 - cobertura * 0.6, fbm(uv));
		c = mix(c, nuvem, d * smoothstep(0.02, 0.25, y) * 0.85);
	}
	c += vec3(1.0, 0.75, 0.45) * (pow(sol, 12.0) * 0.25 * disco + smoothstep(0.9994, 0.9998, sol) * 4.0 * disco) + vec3(0.8, 0.88, 1.0) * smoothstep(0.9990, 0.9994, sol) * estrelas * 1.6;
	COLOR = c;
}
