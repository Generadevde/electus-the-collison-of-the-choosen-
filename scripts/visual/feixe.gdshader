shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Feixe de energia: núcleo branco, borda colorida e pulsos que correm para a frente.
uniform vec3 cor : source_color = vec3(0.25, 0.88, 1.0);
void fragment() {
	float n = abs(dot(NORMAL, VIEW));
	float nucleo = smoothstep(0.75, 1.0, n);
	float pulso = 0.7 + 0.3 * sin(UV.y * 22.0 + TIME * 55.0);
	ALBEDO = mix(cor * 1.8, vec3(2.2), nucleo);
	ALPHA = clamp(pow(n, 2.5) * 0.8 * pulso + nucleo, 0.0, 1.0);
}
