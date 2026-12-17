shader_type spatial;
render_mode cull_back;
// Piso de chapas de metal em coordenadas do mundo.
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 c = floor(w.xz / 4.0);
	vec2 f = fract(w.xz / 4.0);
	float q = h(c);
	if (q > 0.6) { f = fract(f * 2.0); c = floor(w.xz / 2.0); q = h(c + 7.0); }
	float esc = h(floor(w.xz / 4.0)) > 0.6 ? 2.0 : 4.0;
	vec2 b = min(f, 1.0 - f) * esc;
	float d = min(b.x, b.y);
	float aa = fwidth(w.x) + fwidth(w.z) + 0.004;
	float junta = 1.0 - smoothstep(0.03, 0.03 + aa, d);
	float bisel = 1.0 - smoothstep(0.05, 0.16 + aa, d);
	vec3 cor = mix(vec3(0.20, 0.215, 0.24), vec3(0.29, 0.305, 0.33), q);
	cor *= 0.93 + 0.07 * h(floor(w.xz * 22.0)) * smoothstep(0.08, 0.0, aa);
	cor = mix(cor, cor * 1.22, bisel);
	cor = mix(cor, vec3(0.045, 0.05, 0.06), junta);
	// Faixas laranja a cada 16 m, com as bordas escuras.
	vec2 r = abs(fract(w.xz / 16.0 + 0.5) - 0.5) * 16.0;
	float fx = 1.0 - smoothstep(0.14, 0.14 + aa, min(r.x, r.y));
	float traco = step(0.35, fract((r.x < r.y ? w.z : w.x) / 4.0));
	cor = mix(cor, vec3(0.72, 0.23, 0.04), fx * traco * 0.9);
	ALBEDO = cor;
	METALLIC = 0.25;
	ROUGHNESS = mix(0.5, 0.7, q);
	SPECULAR = 0.5;
}
