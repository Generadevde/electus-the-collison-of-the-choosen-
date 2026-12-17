shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Marca de alcance no chão: borda nítida e preenchimento que cresce com o preparo.
uniform vec4 cor : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform float progresso = 0.0;
uniform float alcance = 2.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = length(p.xz) / alcance;
	float borda = smoothstep(0.93, 0.98, r);
	float cheio = 1.0 - smoothstep(progresso - 0.03, progresso, r);
	ALBEDO = cor.rgb;
	ALPHA = max(borda * 0.75, cheio * (0.10 + 0.28 * r)) * smoothstep(0.12, 0.3, r);
}
