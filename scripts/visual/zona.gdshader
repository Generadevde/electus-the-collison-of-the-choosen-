shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// Parede da zona: faixas que sobem, mais fortes junto ao chão.
uniform float raio = 100.0;
uniform vec3 cor : source_color = vec3(0.15, 0.75, 1.0);
void fragment() {
	float h = 1.0 - UV.y;
	float u = UV.x * raio * 1.6;
	float linhas = smoothstep(0.9, 1.0, sin(u * 2.0 + sin(h * 9.0 + TIME)) * 0.5 + 0.5);
	float sobe = smoothstep(0.6, 1.0, sin((h * 22.0 - TIME * 0.8 + sin(u * 0.4)) * 2.0) * 0.5 + 0.5);
	float base = smoothstep(0.35, 0.0, h);
	ALBEDO = cor;
	ALPHA = clamp(0.10 + base * 0.45 + (linhas * 0.25 + sobe * 0.15) * (1.0 - h), 0.0, 0.8) * smoothstep(1.0, 0.6, h);
}
