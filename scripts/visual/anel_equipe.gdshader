shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Anel nos pés com a cor da equipe.
uniform vec3 cor : source_color = vec3(0.3, 0.6, 1.0);
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float anel = smoothstep(0.10, 0.04, abs(r - 0.82));
	ALBEDO = cor * 1.3;
	ALPHA = clamp(anel * 0.9 + (1.0 - smoothstep(0.0, 0.8, r)) * 0.18, 0.0, 1.0);
}
