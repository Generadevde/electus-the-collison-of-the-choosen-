shader_type spatial;
render_mode cull_disabled;
// Água rasa: cor que muda com o ângulo, ondinhas de ruído e pingos quando chove.
global uniform float molhado;
global uniform float vento;
// cores em luz linear
uniform vec3 funda = vec3(0.03, 0.17, 0.21);
uniform vec3 rasa = vec3(0.24, 0.44, 0.50);
uniform float brilho = 0.0;  // lava
// Alturas do terreno (metros), para saber a profundidade sob cada ponto da água.
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform bool tem_alturas = false;
uniform vec2 alt_origem = vec2(0.0);
uniform float alt_lado = 1.0;     // extensão da grade em metros
uniform float alt_n = 2.0;        // amostras por lado
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float onda(vec2 p) { return n(p * 1.1 + TIME * 0.35) + n(p * 2.7 - vec2(TIME * 0.5, TIME * 0.3)) * 0.5; }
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
	float o = onda(w.xz);
	vec2 d = vec2(onda(w.xz + vec2(0.1, 0.0)) - o, onda(w.xz + vec2(0.0, 0.1)) - o) * (0.5 + vento);
	NORMAL = normalize((VIEW_MATRIX * vec4(-d.x, 1.0, -d.y, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// Profundidade sob a água (do que está atrás dela): rasa clara e transparente, funda escura e opaca, espuma na margem.
	float coluna = 3.0;
	vec2 g = (w.xz - alt_origem) / alt_lado;
	if (tem_alturas && g.x >= 0.0 && g.y >= 0.0 && g.x <= 1.0 && g.y <= 1.0) {
		coluna = clamp(w.y - texture(alturas, g * (alt_n - 1.0) / alt_n + 0.5 / alt_n).r, 0.0, 50.0);
	}
	float fundo = smoothstep(0.0, 2.6, coluna);
	float espuma = (1.0 - smoothstep(0.0, 0.3, coluna)) * smoothstep(0.35, 0.8, n(w.xz * 3.0 + TIME * 0.6)) * (1.0 - step(0.01, brilho));
	ALBEDO = mix(mix(rasa, funda, fundo * 0.85), rasa, f * 0.3) + pingos(w.xz * 2.4) * molhado * 0.3 + espuma * 0.55;
	ALPHA = clamp(mix(0.45, 0.97, max(fundo, f)) + espuma, 0.0, 1.0);
	float veia = smoothstep(0.55, 1.1, o);
	EMISSION = mix(funda * 0.5, rasa, veia) * brilho;
	ALPHA = mix(ALPHA, 1.0, step(0.01, brilho));
	ROUGHNESS = 0.22;
	SPECULAR = 0.3;
}
