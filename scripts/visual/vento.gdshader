shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Funil de vento: riscos claros que giram e sobem.
uniform vec3 cor : source_color = vec3(0.75, 0.93, 0.88);

float acaso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p, float volta) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, volta); float b = mod(i.x + 1.0, volta);
	return mix(mix(acaso(vec2(a, i.y)), acaso(vec2(b, i.y)), f.x), mix(acaso(vec2(a, i.y + 1.0)), acaso(vec2(b, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	float alto = 1.0 - UV.y;
	float x = UV.x * 8.0 - TIME * 7.0 + alto * 5.0;
	float n = ruido(vec2(x, alto * 7.0 - TIME * 1.5), 8.0);
	float risco = smoothstep(0.52, 0.8, n) + smoothstep(0.62, 0.7, ruido(vec2(x * 2.0 - TIME * 4.0, alto * 15.0), 16.0)) * 0.6;
	float ponta = smoothstep(0.0, 0.15, alto) * smoothstep(1.0, 0.7, alto);
	ALBEDO = mix(cor * vec3(0.42, 0.72, 0.70), vec3(1.02), smoothstep(0.5, 1.3, risco));
	ALPHA = clamp(risco * 0.62 + 0.07, 0.0, 0.72) * ponta;
}
