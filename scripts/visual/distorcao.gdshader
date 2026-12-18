shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Onda de choque: um anel que se abre e entorta o que está atrás dele. t vai de 0 a 1.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 cor : source_color = vec3(1.0);
uniform float t = 0.0;
uniform float semente = 0.0;
uniform float forca_anel = 1.0;

void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e,0,0,0), vec4(0,e,0,0), vec4(0,0,e,0), vec4(0,0,0,1));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float raio = mix(0.08, 0.9, 1.0 - pow(1.0 - t, 2.2));
	float largura = mix(0.16, 0.07, t);
	float anel = smoothstep(largura, 0.0, abs(r - raio)) * pow(1.0 - t, 1.3) * step(r, 1.0);
	vec2 dir = p / max(r, 0.001);
	vec2 uv = SCREEN_UV - dir * anel * 0.035 * forca_anel;
	ALBEDO = texture(tela, uv).rgb + cor * anel * 0.05;
	ALPHA = clamp(anel * 3.0, 0.0, 1.0);
}
