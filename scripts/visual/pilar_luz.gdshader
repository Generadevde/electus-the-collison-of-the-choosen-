shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Feixe de luz de pé, virado para a câmera: miolo branco que se desfaz em ouro para cima.
uniform vec3 cor : source_color = vec3(1.0, 0.82, 0.35);

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	VERTEX = o + lado * VERTEX.x * length(MODEL_MATRIX[0].xyz) + MODEL_MATRIX[1].xyz * VERTEX.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float alto = 1.0 - UV.y;
	float some = pow(1.0 - alto, 1.3) * smoothstep(0.0, 0.04, alto);
	float nucleo = smoothstep(0.22, 0.0, x);
	float halo = pow(1.0 - x, 2.5);
	float anda = 0.8 + 0.2 * sin(alto * 22.0 - TIME * 9.0);
	ALBEDO = mix(cor * 1.5, vec3(1.8, 1.7, 1.4), nucleo);
	ALPHA = clamp(halo * 0.75 * anda + nucleo * 0.8, 0.0, 1.0) * some;
}
