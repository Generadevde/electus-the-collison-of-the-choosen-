shader_type spatial;
render_mode specular_disabled;
uniform sampler2D mascara : filter_linear_mipmap, repeat_disable;
uniform float tamanho = 300.0;
uniform vec3 grama_a : source_color = vec3(0.30, 0.43, 0.14);
uniform vec3 grama_b : source_color = vec3(0.43, 0.53, 0.20);
uniform vec3 terra : source_color = vec3(0.58, 0.45, 0.30);
global uniform float molhado;
global uniform float nevado;
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
// Anéis de pingos: um por célula, cada um no seu tempo.
float pingos(vec2 p) {
	vec2 i = floor(p);
	float s = fract(sin(dot(i, vec2(91.7, 47.3))) * 4758.5);
	float t = fract(TIME * 1.3 + s);
	float d = length(fract(p) - vec2(0.3 + 0.4 * s, 0.3 + 0.4 * fract(s * 17.0)));
	return (1.0 - smoothstep(0.0, 0.05, abs(d - t * 0.28))) * (1.0 - t);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float m = texture(mascara, w.xz / tamanho + 0.5).r;
	if (abs(w.x) > tamanho * 0.5 || abs(w.z) > tamanho * 0.5) m = 0.0;
	float g = n(w.xz * 0.07) * 0.6 + n(w.xz * 0.4) * 0.4;
	float fino = n(w.xz * 3.0);
	vec3 verde = mix(grama_a, grama_b, smoothstep(0.25, 0.75, g)) * (0.9 + 0.2 * fino);
	vec3 chao = terra * (0.82 + 0.22 * n(w.xz * 1.3) + 0.12 * fino);
	float k = smoothstep(0.35, 0.6, m + (fino - 0.5) * 0.35);
	vec3 cor = mix(verde, chao, k) * (1.0 - molhado * 0.28);
	// Poças na terra batida; neve acumulada no resto.
	float poca = molhado * k * smoothstep(0.52, 0.68, n(w.xz * 0.55 + 31.0));
	cor = mix(cor, vec3(0.16, 0.18, 0.20), poca * 0.7);
	if (poca > 0.05) { cor += pingos(w.xz * 2.2) * poca * 0.25; }
	float neve = nevado * smoothstep(0.15, 0.55, g * 0.5 + fino * 0.2 + nevado * 0.35);
	ALBEDO = mix(cor, vec3(0.84, 0.88, 0.95) * (0.93 + 0.07 * fino), neve * mix(0.95, 0.6, k));
	ROUGHNESS = mix(1.0, 0.45, poca);
}
