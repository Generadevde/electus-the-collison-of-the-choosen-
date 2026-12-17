shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 cor : source_color = vec4(1.0);
void fragment() {
	float h = 1.0 - UV.y;
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = cor.rgb;
	ALPHA = (1.0 - h) * (1.0 - h) * f * 0.55;
}
