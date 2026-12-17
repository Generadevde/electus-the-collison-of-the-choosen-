shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Domo de proteção com células hexagonais, mais forte na borda.
uniform vec3 cor : source_color = vec3(0.22, 0.48, 1.0);
uniform float forca = 1.0;

float hexa(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	g = abs(g);
	return 0.5 - max(dot(g, vec2(0.5, 0.8660254)), g.x);
}

void fragment() {
	float borda = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float linha = smoothstep(0.06, 0.0, hexa(UV * vec2(22.0, 13.0)));
	float onda = 0.6 + 0.4 * sin(UV.y * 16.0 - TIME * 3.5);
	ALBEDO = mix(cor, vec3(0.75, 0.9, 1.0), clamp(linha * 0.5 + pow(borda, 3.0) * 0.6, 0.0, 1.0)) * 1.25;
	ALPHA = clamp(borda * 0.8 + linha * (0.16 + 0.3 * borda) * onda + 0.07, 0.0, 1.0) * forca;
}
