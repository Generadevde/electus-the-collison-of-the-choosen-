shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Barreira de guarda: borda luminosa e faixas que sobem devagar.
uniform float forca = 1.0;
uniform vec3 cor : source_color = vec3(0.3, 0.6, 1.0);
void fragment() {
	float bx = pow(abs(UV.x * 2.0 - 1.0), 6.0);
	float by = pow(abs(UV.y * 2.0 - 1.0), 8.0);
	float faixa = smoothstep(0.85, 1.0, sin((UV.y * 5.0 - TIME * 0.9) * 6.2831) * 0.5 + 0.5);
	ALBEDO = cor;
	ALPHA = (0.10 + 0.7 * max(bx, by) + 0.12 * faixa) * forca;
}
