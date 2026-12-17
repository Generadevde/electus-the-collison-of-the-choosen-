shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Onda de poeira rente ao chão. t vai de 0 a 1.
uniform vec3 cor : source_color = vec3(0.80, 0.68, 0.52);
uniform float t = 0.0;
uniform float semente = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + semente) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = ruido(p * 7.0) * 0.6 + ruido(p * 15.0) * 0.4;
	float ra = mix(0.12, 0.85, 1.0 - pow(1.0 - t, 2.6));
	float larg = mix(0.10, 0.28, t);
	float d = r - ra + (n - 0.5) * 0.22;
	float faixa = smoothstep(larg * 0.35, 0.0, d) * smoothstep(-larg, 0.0, d);
	ALBEDO = cor * mix(0.75, 1.15, n);
	ALPHA = faixa * smoothstep(t * 0.8, t * 0.8 + 0.35, n + 0.15) * (1.0 - t) * 0.85;
}
