shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Barra de vida (e proteção) sempre virada para a câmera.
uniform float vida = 1.0;
uniform float protecao = 0.0;
uniform vec3 cor : source_color = vec3(0.92, 0.25, 0.2);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec3 c = vec3(0.04, 0.05, 0.06);
	bool dentro = UV.x > 0.02 && UV.x < 0.98;
	float x = (UV.x - 0.02) / 0.96;
	if (dentro && UV.y > 0.42 && UV.y < 0.88 && x < vida) c = cor;
	if (dentro && UV.y > 0.12 && UV.y < 0.34 && x < protecao) c = vec3(0.3, 0.6, 1.0);
	ALBEDO = c;
	ALPHA = (UV.y > 0.36 || protecao > 0.0) ? 0.9 : 0.0;
}
